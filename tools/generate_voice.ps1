# Generates the announcer voice lines with Windows SAPI, then beefs them up with ffmpeg.
Add-Type -AssemblyName System.Speech
$root = Split-Path -Parent $PSScriptRoot
$rawDir = Join-Path $PSScriptRoot 'voice_raw'
$outDir = Join-Path $root 'assets\audio\voice'
New-Item -ItemType Directory -Force -Path $rawDir | Out-Null
New-Item -ItemType Directory -Force -Path $outDir | Out-Null

$lines = [ordered]@{
  'round_1'          = 'Round 1'
  'round_2'          = 'Round 2'
  'round_3'          = 'Round 3'
  'fight'            = 'Fight!'
  'ko'               = 'K. O.!'
  'flawless_victory' = 'Flawless victory!'
  'time_up'          = 'Time up!'
  'player_1_wins'    = 'Player 1 wins!'
  'player_2_wins'    = 'Player 2 wins!'
  'kade_wins'        = 'Kade wins!'
  'volt_wins'        = 'Volt wins!'
  'talon_wins'       = 'Talon wins!'
  'magma_wins'       = 'Magma wins!'
  'inferno_blast'    = 'Inferno Blast!'
  'solar_flare'      = 'Solar Flare!'
  'arc_bolt'         = 'Arc Bolt!'
  'thunder_god'      = 'Thunder God!'
  'razor_wind'       = 'Razor Wind!'
  'emerald_tempest'  = 'Emerald Tempest!'
  'magma_wave'       = 'Magma Wave!'
  'eruption'         = 'Eruption!'
}

$fmt = New-Object System.Speech.AudioFormat.SpeechAudioFormatInfo(44100, [System.Speech.AudioFormat.AudioBitsPerSample]::Sixteen, [System.Speech.AudioFormat.AudioChannel]::Mono)

foreach ($name in $lines.Keys) {
  $raw = Join-Path $rawDir ($name + '.wav')
  $out = Join-Path $outDir ($name + '.wav')
  $synth = New-Object System.Speech.Synthesis.SpeechSynthesizer
  $synth.SelectVoice('Microsoft David Desktop')
  $synth.Rate = -2
  $synth.Volume = 100
  $synth.SetOutputToWaveFile($raw, $fmt)
  $text = [System.Security.SecurityElement]::Escape($lines[$name])
  $ssml = "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'><prosody rate='-8%' pitch='-12%'>$text</prosody></speak>"
  try { $synth.SpeakSsml($ssml) } catch { $synth.Speak($lines[$name]) }
  $synth.SetOutputToNull()
  $synth.Dispose()
  & ffmpeg -y -loglevel error -i $raw -af "asetrate=44100*0.80,aresample=44100,atempo=1.04,aecho=0.8:0.6:42|118:0.32|0.18,acompressor=threshold=-15dB:ratio=3:attack=5:release=140,volume=1.25" -ar 44100 -ac 1 $out
  if ($LASTEXITCODE -eq 0) { Write-Output "voice $name" } else { Write-Output "FAILED $name" }
}
