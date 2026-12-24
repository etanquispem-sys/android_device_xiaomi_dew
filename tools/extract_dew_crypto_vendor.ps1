param([Parameter(Mandatory=$true)][string]$OtaRoot,[Parameter(Mandatory=$true)][string]$AndroidBuildTop)
$ErrorActionPreference='Stop'
Set-StrictMode -Version Latest
$OtaRoot=(Resolve-Path -LiteralPath $OtaRoot).Path
$AndroidBuildTop=(Resolve-Path -LiteralPath $AndroidBuildTop).Path
$Tree=Split-Path -Parent $PSScriptRoot
$Out=Join-Path $AndroidBuildTop 'vendor\xiaomi\dew'
$Prop=Join-Path $Out 'proprietary'
if(Test-Path -LiteralPath $Out){throw "Refusing to overwrite existing path: $Out"}
$Map=[System.Collections.Generic.List[object]]::new()
function Add-Blob([string]$Src,[string]$Dst){
  $Full=Join-Path $OtaRoot $Src
  if(-not(Test-Path -LiteralPath $Full -PathType Leaf)){throw "Missing required OTA file: $Full"}
  $Map.Add([pscustomobject]@{Source=$Full;From=$Src;To=$Dst})
}
Add-Blob 'vendor_fs\bin\teei_daemon' 'vendor\bin\teei_daemon'
Add-Blob 'vendor_fs\bin\hw\android.hardware.security.keymint@3.0-service.beanpod' 'vendor\bin\hw\android.hardware.security.keymint@3.0-service.beanpod'
Add-Blob 'vendor_fs\bin\hw\android.hardware.gatekeeper-service.beanpod' 'vendor\bin\hw\android.hardware.gatekeeper-service.beanpod'
$Libs=@(
'android.hardware.gatekeeper-V1-ndk.so','android.hardware.security.keymint-V3-ndk.so',
'android.hardware.security.rkp-V3-ndk.so','android.hardware.security.secureclock-V1-ndk.so',
'android.hardware.security.sharedsecret-V1-ndk.so','libTEECommon.so',
'lib_android_keymaster_keymint_utils.so','libbase.so','libbinder.so','libcppbor.so',
'libcppbor_external.so','libcppcose_rkp.so','libcrypto.so','libhardware.so','libhidlbase.so',
'libkeymaster_messages.so','libkeymaster_portable.so','libkeymint.so',
'libpuresoftkeymasterdevice.so','libsoft_attestation_cert.so','libutils.so','libcutils.so',
'libc++.so','libteei_daemon_vfs.so'
)
foreach($n in $Libs){Add-Blob "vendor_fs\lib64\$n" "vendor\lib64\$n"}
Add-Blob 'vendor_fs\etc\vintf\manifest\android.hardware.security.keymint-service.beanpod.xml' 'vendor\etc\vintf\manifest\android.hardware.security.keymint-service.beanpod.xml'
Add-Blob 'vendor_fs\etc\vintf\manifest\android.hardware.gatekeeper-service.beanpod.xml' 'vendor\etc\vintf\manifest\android.hardware.gatekeeper-service.beanpod.xml'
foreach($n in @('libbinder_ndk.so','libvndksupport.so','liblog.so')){
  Add-Blob "system_partition_audit\system_fs\system\lib64\$n" "system\lib64\vendor_hal\$n"
}
$ApexSrc=Join-Path $OtaRoot 'system_partition_audit\system_fs\system\lib64\libapexsupport.so'
$ApexTree=Join-Path $Tree 'recovery\root\system\lib64\vendor_hal\libapexsupport.so'
if(-not(Test-Path -LiteralPath $ApexSrc -PathType Leaf) -or -not(Test-Path -LiteralPath $ApexTree -PathType Leaf)){throw 'libapexsupport.so missing in OTA or device tree'}
$ApexHash=(Get-FileHash -Algorithm SHA256 $ApexSrc).Hash
if($ApexHash -ne (Get-FileHash -Algorithm SHA256 $ApexTree).Hash){throw 'libapexsupport.so does not match the Android 17 OTA'}
$TA=Join-Path $OtaRoot 'vendor_fs\thh\ta'
if(-not(Test-Path -LiteralPath $TA -PathType Container)){throw "Missing TA directory: $TA"}
$Tas=@(Get-ChildItem $TA -File -Filter '*.ta' | Sort-Object Name)
if($Tas.Count -lt 1){throw 'No Microtrust .ta files were found'}
foreach($f in $Tas){$Map.Add([pscustomobject]@{Source=$f.FullName;From="vendor_fs\thh\ta\$($f.Name)";To="vendor\thh\ta\$($f.Name)"})}
# All inputs are checked before the staging directory is created.
New-Item -ItemType Directory -Force -Path $Prop | Out-Null
$List=[System.Collections.Generic.List[string]]::new()
$Sums=[System.Collections.Generic.List[string]]::new()
$Mks=[System.Collections.Generic.List[string]]::new()
foreach($e in $Map){
  $dest=Join-Path $Prop $e.To
  New-Item -ItemType Directory -Force -Path (Split-Path -Parent $dest) | Out-Null
  Copy-Item -LiteralPath $e.Source -Destination $dest
  $hash=(Get-FileHash -Algorithm SHA256 $dest).Hash
  $List.Add("$($e.From) -> $($e.To)")
  $Sums.Add("$hash  $($e.To)")
  $src='vendor/xiaomi/dew/proprietary/'+$e.To.Replace('\','/')
  if($e.To.StartsWith('vendor\')){$dst='$(TARGET_COPY_OUT_VENDOR)/'+$e.To.Substring(7).Replace('\','/')}
  elseif($e.To.StartsWith('system\')){$dst='$(TARGET_COPY_OUT_SYSTEM)/'+$e.To.Substring(7).Replace('\','/')}
  else{throw "Unsupported target: $($e.To)"}
  $Mks.Add($src+':'+$dst)
}
$Mk=[System.Collections.Generic.List[string]]::new()
$Mk.Add('# Generated from the matching dew OS4.0.8.0.XBNMIXM OTA.')
$Mk.Add('# Proprietary blobs are local and are not committed to the device-tree repository.')
$Slash=[char]92
$Mk.Add('PRODUCT_COPY_FILES += '+$Slash)
for($i=0;$i -lt $Mks.Count;$i++){
  if($i -lt $Mks.Count-1){$Mk.Add('    '+$Mks[$i]+' '+$Slash)}else{$Mk.Add('    '+$Mks[$i])}
}
$List.Add("OTA libapexsupport.so verified identical to device-tree copy; SHA256=$ApexHash")
$List.Add('Stock microtrust.rc, init_thh, Soter keybox provisioning and post-fs-data directory creation are intentionally excluded.')
$List.Add('Only .ta trustlet files are copied; zero-byte isee_model.json is excluded.')
Set-Content (Join-Path $Out 'proprietary-files.txt') $List -Encoding UTF8
Set-Content (Join-Path $Out 'SHA256SUMS.txt') $Sums -Encoding ASCII
Set-Content (Join-Path $Out 'dew-vendor.mk') $Mk -Encoding ASCII
@'
# dew recovery crypto vendor staging

Generated from the matching OS4.0.8.0.XBNMIXM OTA.
Contains only the 64-bit TEE, KeyMint AIDL v3, Gatekeeper AIDL dependencies,
VINTF declarations and Microtrust TA files needed for recovery integration.

This local vendor folder is intentionally outside the public device-tree
repository. Do not publish proprietary blobs. The device-tree product file
inherits vendor/xiaomi/dew/dew-vendor.mk when this folder exists.

The stock libapexsupport.so is already present in recovery/root and was
verified byte-identical to the OTA. No separate duplicate is staged.

Stock init_thh, Soter keybox provisioning and post-fs/post-fs-data scripts
are excluded. They are not prerequisites for the first dm-default-key mount
and some actions require /data to be mounted first.

No key blobs, credentials or RPMB contents are included.
'@ | Set-Content (Join-Path $Out 'README.md') -Encoding UTF8
[pscustomobject]@{Destination=$Out;CopiedFiles=$Map.Count;TrustletFiles=$Tas.Count;Bytes=(Get-ChildItem $Prop -Recurse -File|Measure-Object Length -Sum).Sum;ApexSupportSHA256=$ApexHash} | Format-List
