param(
  [Parameter(Mandatory = $true)][string]$Repo,
  [Parameter(Mandatory = $true)][string]$RunId,
  [Parameter(Mandatory = $true)][string]$Token,
  [int]$IntervalSeconds = 20
)

$ErrorActionPreference = 'Stop'
$headers = @{
  Authorization = "Bearer $Token"
  'User-Agent'  = 'dsh-ci-watch'
  Accept        = 'application/vnd.github+json'
}

$last = ''
while ($true) {
  try {
    $run = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/actions/runs/$RunId" -Headers $headers -TimeoutSec 30
  } catch {
    Write-Output ("[{0}] poll failed: {1}" -f (Get-Date -Format 'HH:mm:ss'), $_.Exception.Message)
    Start-Sleep -Seconds $IntervalSeconds
    continue
  }
  $line = "status=$($run.status) conclusion=$($run.conclusion)"
  if ($line -ne $last) {
    Write-Output ("[{0}] {1}" -f (Get-Date -Format 'HH:mm:ss'), $line)
    $last = $line
  }
  if ($run.status -eq 'completed') {
    Write-Output "RUN_URL=$($run.html_url)"
    if ($run.conclusion -eq 'success') {
      Write-Output 'BUILD_OK'
      exit 0
    }
    Write-Output "BUILD_FAIL conclusion=$($run.conclusion)"
    try {
      $jobs = Invoke-RestMethod -Uri "https://api.github.com/repos/$Repo/actions/runs/$RunId/jobs" -Headers $headers -TimeoutSec 30
      foreach ($job in $jobs.jobs) {
        if ($job.conclusion -ne 'success') {
          Write-Output ("FAILED_JOB {0} ({1}) {2}" -f $job.name, $job.conclusion, $job.html_url)
        }
      }
    } catch {
      Write-Output "JOB_LIST_FAILED $($_.Exception.Message)"
    }
    exit 1
  }
  Start-Sleep -Seconds $IntervalSeconds
}
