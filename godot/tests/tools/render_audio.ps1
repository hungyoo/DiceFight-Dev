# 把網頁版 systems/audio.js 即時合成的音樂、音效算成 WAV，放到 godot/audio/。
# 網頁版改了音樂或音效後重跑（需要 Windows 內建的 Edge，約 10 秒）：
#   powershell -ExecutionPolicy Bypass -File godot\tests\tools\render_audio.ps1
param([string]$Out = (Join-Path $PSScriptRoot '..\..\audio'))
$ErrorActionPreference = 'Stop'
$port = 8791
$js = [IO.File]::ReadAllText((Join-Path $PSScriptRoot '..\..\..\systems\audio.js'))
# 起點錯開不到一個取樣，避免音量還沒歸零就出聲而爆音
$js = $js.Replace('sfx(name.slice(4),0)', 'sfx(name.slice(4),.00001)')
$html = @"
<!DOCTYPE html><meta charset="utf-8"><script src="/audio.js"></script><script>
const SR=44100;
function wav(f){const n=f.length,b=new ArrayBuffer(44+n*2),v=new DataView(b),w=(o,s)=>[...s].forEach((c,i)=>v.setUint8(o+i,c.charCodeAt(0)));
 w(0,'RIFF');v.setUint32(4,36+n*2,true);w(8,'WAVEfmt ');v.setUint32(16,16,true);v.setUint16(20,1,true);v.setUint16(22,1,true);v.setUint32(24,SR,true);v.setUint32(28,SR*2,true);v.setUint16(32,2,true);v.setUint16(34,16,true);w(36,'data');v.setUint32(40,n*2,true);
 for(let i=0;i<n;i++)v.setInt16(44+i*2,Math.max(-1,Math.min(1,f[i]))*32767,true);return b;}
const post=(n,b)=>fetch('/save/'+n,{method:'POST',body:b});
const stat=(n,d)=>{let p=0,e=0,at=0;d.forEach((x,i)=>{if(Math.abs(x)>p){p=Math.abs(x);at=i;}e+=x*x;});return n+' '+(d.length/SR).toFixed(3)+'s peak '+p.toFixed(3)+' at '+(at/SR).toFixed(3)+'s rms '+Math.sqrt(e/d.length).toFixed(4)+'\n';};
(async()=>{let log='';try{
 // 音樂：連算兩輪取第二輪，前一輪的尾音會接到開頭，循環時聽不出接縫
 for(const [n,bpm] of [['story',76],['battle',140]]){const L=128*60/bpm/4,k=Math.round(L*SR),d=await MUSIC.render(n,Math.ceil(L*2)+1),s=d.slice(k,2*k);
  log+=stat('music_'+n,s);await post('music_'+n+'.wav',wav(s));}
 // 音效：去掉頭尾的無聲；骰子每次都不太一樣，所以做三種
 for(const [f,n,sec] of [['dice_1','dice',1.6],['dice_2','dice',1.6],['dice_3','dice',1.6],['dice_stop','diceStop',.4],['deal','deal',.4],['hit','hit',.6],['block','block',.5]]){
  let d=await MUSIC.render('sfx:'+n,sec),a=0,e=d.length;while(a<e&&Math.abs(d[a])<.0002)a++;while(e>a&&Math.abs(d[e-1])<.0002)e--;
  d=d.slice(Math.max(0,a-20),Math.min(d.length,e+400));log+=stat(f,d);await post(f+'.wav',wav(d));}
 }catch(e){log+='ERROR '+e.stack;}
 await post('done',log);})();
</script>
"@
New-Item -ItemType Directory -Force $Out | Out-Null
$edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
$profileDir = Join-Path $env:TEMP 'dicefight_audio_edge'
$server = New-Object System.Net.HttpListener
$server.Prefixes.Add("http://localhost:$port/")
$server.Start()
$browser = Start-Process $edge -PassThru -ArgumentList '--headless=new', '--disable-gpu', '--no-first-run', "--user-data-dir=`"$profileDir`"", "http://localhost:$port/"
$report = $null
try {
	while ($null -eq $report) {
		$wait = $server.BeginGetContext($null, $null)
		if (-not $wait.AsyncWaitHandle.WaitOne(60000)) { throw '瀏覽器 60 秒沒有回應' }
		$c = $server.EndGetContext($wait)
		$name = Split-Path $c.Request.Url.AbsolutePath -Leaf
		if ($c.Request.HttpMethod -eq 'POST') {
			$m = New-Object IO.MemoryStream
			$c.Request.InputStream.CopyTo($m)
			if ($name -eq 'done') { $report = [Text.Encoding]::UTF8.GetString($m.ToArray()) }
			elseif ($name -match '^[a-z0-9_]+\.wav$') { [IO.File]::WriteAllBytes((Join-Path $Out $name), $m.ToArray()) }
		} elseif ($name -eq 'favicon.ico') {
			$c.Response.StatusCode = 404
		} else {
			$isJs = $name -eq 'audio.js'
			$body = [Text.Encoding]::UTF8.GetBytes($(if ($isJs) { $js } else { $html }))
			$c.Response.ContentType = $(if ($isJs) { 'text/javascript; charset=utf-8' } else { 'text/html; charset=utf-8' })
			$c.Response.OutputStream.Write($body, 0, $body.Length)
		}
		$c.Response.Close()
	}
} finally {
	$server.Stop()
	if (-not $browser.HasExited) { taskkill /T /F /PID $browser.Id | Out-Null }
}
$report