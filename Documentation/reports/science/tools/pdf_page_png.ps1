# Renders pages of a PDF to PNG pictures with Windows' own PDF reader (Windows.Data.Pdf), so a paper's
# figures and scanned pages can be looked at on a PC without PyMuPDF. Nothing is installed.
#
# Usage (Windows PowerShell 5.1):
#   powershell -NoProfile -ExecutionPolicy Bypass -File Documentation/reports/science/tools/pdf_page_png.ps1 `
#       -Pdf <file.pdf> -OutDir <folder> [-Pages "3,5-7"] [-Width 1600]
#
# Writes <OutDir>/page_<n>.png (n from 1). Without -Pages it prints the page count and stops.
# Keep the pictures of subscription papers out of git: use a folder under .sim_output/.
# The text of a PDF comes from `pdftotext -layout <file.pdf> <file.txt>` (it ships with Git for Windows).
param(
    [Parameter(Mandatory = $true)][string]$Pdf,
    [string]$OutDir = "",
    [string]$Pages = "",
    [int]$Width = 1600
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Runtime.WindowsRuntime
[void][Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
[void][Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType = WindowsRuntime]
[void][Windows.Storage.Streams.InMemoryRandomAccessStream, Windows.Storage.Streams, ContentType = WindowsRuntime]

$extensions = [System.WindowsRuntimeSystemExtensions].GetMethods()
$asTaskOfResult = ($extensions | Where-Object {
        $_.Name -eq "AsTask" -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$asTaskOfAction = ($extensions | Where-Object {
        $_.Name -eq "AsTask" -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq "IAsyncAction" })[0]

function Wait-Result($operation, [Type]$resultType) {
    $task = $asTaskOfResult.MakeGenericMethod($resultType).Invoke($null, @($operation))
    $task.Wait() | Out-Null
    return $task.Result
}

function Wait-Action($action) {
    $task = $asTaskOfAction.Invoke($null, @($action))
    $task.Wait() | Out-Null
}

$fullPdf = (Resolve-Path -LiteralPath $Pdf).Path
$file = Wait-Result ([Windows.Storage.StorageFile]::GetFileFromPathAsync($fullPdf)) ([Windows.Storage.StorageFile])
$document = Wait-Result ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($file)) ([Windows.Data.Pdf.PdfDocument])
Write-Output ("{0}: {1} pages" -f (Split-Path -Leaf $fullPdf), $document.PageCount)
if ($Pages -eq "") { return }
if ($OutDir -eq "") { throw "Give -OutDir with -Pages." }
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$fullOut = (Resolve-Path -LiteralPath $OutDir).Path

$numbers = New-Object System.Collections.Generic.List[int]
foreach ($part in $Pages.Split(",")) {
    $ends = $part.Trim().Split("-")
    $first = [int]$ends[0]
    $last = [int]$ends[$ends.Length - 1]
    for ($n = $first; $n -le $last; $n++) { $numbers.Add($n) }
}

foreach ($n in $numbers) {
    if ($n -lt 1 -or $n -gt $document.PageCount) { Write-Output ("page {0}: not in the document" -f $n); continue }
    $page = $document.GetPage([uint32]($n - 1))
    $options = New-Object Windows.Data.Pdf.PdfPageRenderOptions
    $options.DestinationWidth = [uint32]$Width
    $stream = New-Object Windows.Storage.Streams.InMemoryRandomAccessStream
    Wait-Action ($page.RenderToStreamAsync($stream, $options))
    $target = Join-Path $fullOut ("page_{0}.png" -f $n)
    $reader = [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($stream.GetInputStreamAt(0))
    $output = [System.IO.File]::Create($target)
    $reader.CopyTo($output)
    $output.Close()
    $reader.Close()
    $page.Dispose()
    Write-Output ("wrote {0}" -f $target)
}
