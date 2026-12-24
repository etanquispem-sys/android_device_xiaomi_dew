# BoardConfig.mk v0.11 - dew (Redmi 15C 4G, MT6768)
#
# Leyenda (siempre en lineas aparte, nunca detras de un valor):
#   [V] verificado en tus imagenes, en fastboot o en lsmod
#   [R] patron de un arbol OFRP publico de MT6769H que compila
#   [E] plantilla estandar
#   [?] pendiente
# Regla de estilo: ningun comentario en la misma linea que un valor. En make, el espacio antes
# de un # queda dentro del valor y rompe ifeq(...,true) y las listas.

DEVICE_PATH := device/xiaomi/dew

# Minimal manifest [R]
ALLOW_MISSING_DEPENDENCIES := true
BUILD_BROKEN_DUP_RULES := true
BUILD_BROKEN_ELF_PREBUILT_PRODUCT_COPY_FILES := true

# A/B [V] ro.build.ab_update=true, Virtual A/B con compresion
AB_OTA_UPDATER := true
# AOSP exige AB_OTA_PARTITIONS cuando hay AB_OTA_UPDATER (error del build #5, Makefile:4904).
# Lista = particiones de arranque con slot _a/_b [V] segun fastboot getvar all (has-slot: yes).
AB_OTA_PARTITIONS := boot init_boot vendor_boot dtbo vbmeta vbmeta_system vbmeta_vendor
# Marcador de diagnostico (se puede quitar despues). Sale en el log como "warning: DEW-DIAG ..."
# y dice con certeza que version del arbol uso el build y que valor tenia AB_OTA_PARTITIONS.
$(warning DEW-DIAG v0.11 AB_OTA_PARTITIONS=$(AB_OTA_PARTITIONS))

# Arquitectura [V] abi arm64-v8a, zygote64_32. Variantes [E] conservadoras
TARGET_ARCH := arm64
TARGET_ARCH_VARIANT := armv8-a
TARGET_CPU_ABI := arm64-v8a
TARGET_CPU_ABI2 :=
TARGET_CPU_VARIANT := generic
TARGET_2ND_ARCH := arm
TARGET_2ND_ARCH_VARIANT := armv8-a
TARGET_2ND_CPU_ABI := armeabi-v7a
TARGET_2ND_CPU_ABI2 := armeabi
TARGET_2ND_CPU_VARIANT := generic

# Plataforma [V] mt6768, ro.product.board=dew
TARGET_BOARD_PLATFORM := mt6768
TARGET_BOOTLOADER_BOARD_NAME := dew
# [E] el kernel es el de boot.img stock; si el log pide kernel, se quita
TARGET_NO_BOOTLOADER := true
TARGET_NO_KERNEL := true
# [R]
# KeyMint anti-rollback inputs MUST match the installed Android system.
# Live device evidence: ro.build.version.release=17; ro.build.version.security_patch=2026-11-01.
# ro.vendor.build.version.release=15 and ro.vendor.build.version.security_patch is empty.
# Do not use placeholder/future patch levels: they can make existing KeyMint blobs unusable.
PLATFORM_VERSION := 17
PLATFORM_VERSION_LAST_STABLE := $(PLATFORM_VERSION)
PLATFORM_SECURITY_PATCH := 2026-11-01
# VENDOR_SECURITY_PATCH intentionally unset: the installed firmware reports this property empty.

# Header vendor_boot v4 [V]. Direcciones absolutas: kernel 0x40080000, ramdisk 0x47c80000, tags y dtb 0x4bc80000.
# La division base 0x40078000 + offsets reproduce esas direcciones y coincide con el arbol MT6769H de referencia [R]:
# 0x40078000+0x00008000=0x40080000 | +0x07c08000=0x47c80000 | +0x0bc08000=0x4bc80000
BOARD_BOOT_HEADER_VERSION := 4
BOARD_KERNEL_PAGESIZE := 4096
BOARD_KERNEL_BASE := 0x40078000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x07c08000
BOARD_KERNEL_TAGS_OFFSET := 0x0bc08000
BOARD_DTB_OFFSET := 0x0bc08000
# cmdline de vendor_boot [V], identico al del arbol de referencia [R]
BOARD_KERNEL_CMDLINE := bootopt=64S3,32N2,64N2
BOARD_MKBOOTIMG_ARGS += --header_version 4 --pagesize 4096
BOARD_MKBOOTIMG_ARGS += --kernel_offset 0x00008000 --ramdisk_offset 0x07c08000
BOARD_MKBOOTIMG_ARGS += --tags_offset 0x0bc08000 --dtb_offset 0x0bc08000

# DTB de vendor_boot [V]: mkbootimg exige un DTB no vacio en vendor_boot v4 (error del build #8).
# Extraerlo del vendor_boot.img stock y guardarlo como prebuilt/dtb (ver README).
ifeq ($(wildcard $(DEVICE_PATH)/prebuilt/dtb),)
$(error Falta $(DEVICE_PATH)/prebuilt/dtb: extraerlo del vendor_boot.img stock, ver README)
endif
BOARD_MKBOOTIMG_ARGS += --dtb $(DEVICE_PATH)/prebuilt/dtb

# Recovery dentro de vendor_boot [V] (documentacion AOSP de vendor_boot)
BOARD_MOVE_RECOVERY_RESOURCES_TO_VENDOR_BOOT := true
BOARD_INCLUDE_RECOVERY_RAMDISK_IN_VENDOR_BOOT := true
# [V] el formato stock es LZ4 legacy. BOARD_RAMDISK_USE_LZ4 es el flag de AOSP; si el log lo ignora, se revisa
BOARD_RAMDISK_USE_LZ4 := true

# Tamanos de particion [V] fastboot getvar all: boot y vendor_boot 0x4000000, init_boot 0x800000
BOARD_BOOTIMAGE_PARTITION_SIZE := 67108864
BOARD_INIT_BOOT_IMAGE_PARTITION_SIZE := 8388608
BOARD_VENDOR_BOOTIMAGE_PARTITION_SIZE := 67108864
# [V] super = 0x240000000 = 9663676416 B, sin slot (Virtual A/B).
# Particiones dinamicas [?]: NO se activan en este build para no introducir errores nuevos
# en un arbol que aun no compila limpio. Activar en un build aparte, junto con las lineas
# comentadas de device.mk. Nombres de particion [V] segun el stock; tamano del grupo [E]
# = super menos 4 MiB (9663676416 - 4194304 = 9659482112), valor habitual en Virtual A/B.
# BOARD_SUPER_PARTITION_SIZE := 9663676416
# BOARD_SUPER_PARTITION_GROUPS := xiaomi_dynamic_partitions
# BOARD_XIAOMI_DYNAMIC_PARTITIONS_SIZE := 9659482112
# BOARD_XIAOMI_DYNAMIC_PARTITIONS_PARTITION_LIST := system system_ext vendor product mi_ext vendor_dlkm odm_dlkm system_dlkm

# Sistemas de archivos [V] /data es f2fs
TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
# [R]
BOARD_SUPPRESS_SECURE_ERASE := true

# /metadata [V] f2fs
BOARD_USES_METADATA_PARTITION := true
BOARD_ROOT_EXTRA_FOLDERS += metadata

# Workaround error rsync "cannot delete non-empty directory: root/vendor" (build #7).
# [V] Patron confirmado en arboles TWRP publicos (Sony akari, comentario identico):
# "Workaround for error copying vendor files to recovery ramdisk -> TARGET_COPY_OUT_VENDOR := vendor"
# TARGET_COPY_OUT_VENDOR no activa el cheque de BOARD_PRODUCTIMAGE_FILE_SYSTEM_TYPE
# (ese cheque es solo para TARGET_COPY_OUT_PRODUCT). Por eso es seguro definirla aqui.
TARGET_COPY_OUT_VENDOR := vendor

# Recovery e interfaz
TARGET_RECOVERY_FSTAB := $(DEVICE_PATH)/recovery.fstab
# [V] densidad 320 y resolucion 720x1600
TARGET_SCREEN_DENSITY := 320
TARGET_SCREEN_WIDTH := 720
TARGET_SCREEN_HEIGHT := 1600
# [R] si los colores salen invertidos, se cambia el formato de pixel
TW_THEME := portrait_hdpi
TARGET_RECOVERY_PIXEL_FORMAT := RGBX_8888
TW_FRAMERATE := 60
# Brillo [V] (max_brightness leido en el telefono con adb + su: 4095). OrangeFox exige TW_MAX_BRIGHTNESS (error del build #3, orangefox.mk:709).
# El valor por defecto es ~58% del maximo (antes 1200 de 2047). Comando usado:
#   adb shell cat /sys/class/leds/lcd-backlight/max_brightness
TW_BRIGHTNESS_PATH := /sys/class/leds/lcd-backlight/brightness
TW_MAX_BRIGHTNESS := 4095
TW_DEFAULT_BRIGHTNESS := 2400
TW_EXTRA_LANGUAGES := true
TW_USE_TOOLBOX := true
TW_INCLUDE_REPACKTOOLS := true
TW_INCLUDE_RESETPROP := true
TW_INCLUDE_LIBRESETPROP := true
TWRP_INCLUDE_LOGCAT := true
TARGET_USES_LOGD := true
TW_SCREEN_BLANK_ON_BOOT := true
TW_HAS_MTP := true
RECOVERY_SDCARD_ON_DATA := true
TW_EXCLUDE_TWRPAPP := true
TW_INCLUDE_FB2PNG := true
TARGET_USES_MKE2FS := true
TW_INCLUDE_NTFS_3G := true
TW_INCLUDE_FUSE_EXFAT := true
TW_INCLUDE_FUSE_NTFS := true

# fastbootd [R] nombre del flag confirmado en el arbol de referencia. El recovery stock lo trae [V]
TW_INCLUDE_FASTBOOTD := true

# Touch [V]: Novatek NT36528 por SPI (NVTCapacitiveTouchScreen, bus SPI).
# Sus modulos viven en vendor_dlkm y NO estan en el recovery stock.
# Orden segun dependencias de lsmod [V]: lct_tp -> xiaomi_touch -> nt36528_spi.
# El resto (miev, mtk_disp_notify, mtk_panel_ext, spi-mt65xx, paneles p15a) ya va en vendor_boot [V].
# Se cargan con insmod desde init.recovery.mt6768.rc. Los .ko estan en recovery/root/lib/modules/dew/ (copiados del vendor_dlkm stock OS4.0.8.0.XBNMIXM [V]).
# TW_LOAD_VENDOR_MODULES queda desactivado: el cargador de TWRP necesita montar /vendor_dlkm o un modules.dep propio.
# TW_LOAD_VENDOR_MODULES := "lct_tp.ko xiaomi_touch.ko nt36528_spi.ko"

# [?] Pendiente: TW_INPUT_BLACKLIST
# [?] TW_EXCLUDE_DEFAULT_USB_INIT no se activa: init.recovery.mt6768.rc fija musb-hdrc + configfs [V]

# Keep the device recovery.fstab authoritative. TeamWin otherwise reparses the
# mounted vendor fstab and replaces /data and /metadata with stock entries;
# dew stock fstab has no explicit metadata_encryption= token.
TW_SKIP_ADDITIONAL_FSTAB := true

# Crypto / metadata encryption [V]
# Stock fstab confirms F2FS + FBE v2 + dm-default-key metadata encryption.
# Stock vendor contains KeyMint AIDL v3, Gatekeeper AIDL, Microtrust TEE and their init/VINTF declarations.
# Recovery must stage compatible vendor services, VINTF, libraries, device nodes and SELinux policy;
# enabling the TWRP crypto implementation alone is necessary but not sufficient.
TW_INCLUDE_CRYPTO := true
# Android.mk in the selected TWRP tree enables TW_INCLUDE_FBE_METADATA_DECRYPT with TW_INCLUDE_CRYPTO.
# Keep this explicit for forks that consume the device flag directly.
# Do not enable early media preparation until /data metadata mapping + FBE credential unlock pass.
