# dew Recovery — estado del árbol de trabajo
Fecha de auditoría: 2026-12-24
Repositorio: etanquispem-sys/android_device_xiaomi_dew
Base revisada: main @ 6c707c2703de61678e74c6410d57890a5d0b629e
Firmware observado: OS4.0.8.0.XBNMIXM / Android 17 (API 37)
Dispositivo: Redmi 15C 4G / dew

## Estado real
- Prototipo experimental; no declarar estable.
- La imagen de prueba v8 está instalada en vendor_boot_b. SHA-256 verificado localmente: 2CC67EA28026DE2252F66F2DAA36461286F591ACF0C417B90FE0C49693A6D4B3.
- v8 es un repack y no fue producida mediante una compilación nativa reproducible de este árbol.
- /data no monta ni descifra en recovery. Android activo usa F2FS sobre dm-62; TWRP debe crear primero el mapeo de metadata encryption antes de montar F2FS y resolver después FBE v2.
- Firmware stock observado: F2FS + inlinecrypt + fileencryption=aes-256-xts:aes-256-cts:v2 + keydirectory=/metadata/vold/metadata_encryption.
- La fstab del repositorio en main NO tiene habilitadas las particiones lógicas: sus líneas son comentarios. La documentación previa que decía que estaban declaradas/activas era incorrecta y se corrige aquí.

## Hallazgos confirmados en la revisión estática de main
1. recovery.fstab: las ocho particiones lógicas (system, system_ext, vendor, product, mi_ext, vendor_dlkm, odm_dlkm, system_dlkm) aparecen solo en un comentario; no se generan entradas activas.
2. recovery.fstab /data: incluye fileencryption, pero no expresa el keydirectory de metadata encryption ni demuestra/crea el mapping dm-default-key. No activar flags de cifrado por tanteo: debe diseñarse contra la implementación exacta de TWRP y los servicios vendor.
3. BoardConfig.mk: PLATFORM_SECURITY_PATCH está fijado a 2127-12-31. Es un valor futuro artificial y debe sustituirse por el nivel real del firmware/build o retirarse si la base de build no lo exige. No se ha cambiado en este PR.
4. BoardConfig.mk: PLATFORM_VERSION := 99.87.36 es un marcador no convencional; necesita confirmación frente a la base TWRP elegida antes de construir.
5. BoardConfig.mk: se fija AB_OTA_PARTITIONS y se declara vendor_boot v4; falta comprobarlo mediante un build limpio y comparar el resultado con las imágenes stock.
6. init.recovery.mt6768.rc: ejecuta insmod para tres módulos touch. La mera presencia de los .ko no demuestra compatibilidad con el kernel del recovery; se requiere validar vermagic, símbolos, dependencias y carga en runtime.
7. El árbol contiene tres módulos .ko de touch, pero no un vendor tree ni los ejecutables/dependencias completos de KeyMint, Gatekeeper, TEE o vibrator.
8. El árbol no contiene workflow GitHub Actions ni configuración CI en .github; no hay build automático configurado.
9. El README anterior refería un workflow externo “TWRP Recovery Builder 2024” sin workflow local ni ejecución que lo validase. Se reemplazó por instrucciones explícitamente no validadas.

## Cifrado y /data
- Android activo presenta /data como F2FS sobre dm-62; userdata raw no es directamente el filesystem que debe montar recovery.
- La cadena de metadata encryption debe crear el mapping correcto antes del mount F2FS.
- Después debe integrarse la ruta FBE v2 y la autenticación del usuario mediante los servicios compatibles de KeyMint/Keymaster, Gatekeeper y TEE.
- TW_INCLUDE_CRYPTO por sí solo no copia blobs vendor, no crea el mapping dm-default-key y no prueba descifrado.
- No añadir blobs sueltos ni importar RC que arranquen servicios sin comprobar dependencias ELF, ABI, Binder, VINTF, init, nodos y SELinux.

## Compatibilidad de base
- La FAQ oficial de TeamWin consultada (2026-12-24) describe Android 12.1+ para la línea TWRP indicada; no certifica por sí misma Android 17/API 37.
- Antes de modificar macros o fstab, fijar manifest, branch y commits exactos del framework y comprobar que compilan.
- Referencia: https://twrp.me/faq/howtocompiletwrp.html
- Lista oficial de pruebas funcionales: https://test.twrp.me/faq/OfficialMaintainer.html

## Próximas etapas
1. Obtener un host Linux de build con recursos suficientes y registrar versiones de repo, Java, clang y herramientas.
2. Fijar manifest/base TWRP y sincronizar fuentes; compilar una base limpia sin parches dew.
3. Corregir únicamente errores reproducibles del build y registrar logs.
4. Validar vendor_boot v4, DTB, offsets, tamaño y compresión con mkbootimg/unpackbootimg.
5. Validar particiones físicas y lógicas individualmente en modo solo lectura; no habilitar todas en bloque.
6. Integrar módulos touch y HAL vendor con dependencias verificadas.
7. Diseñar e implementar dm-default-key + FBE v2 con soporte real de framework/vendor.
8. Validar ADB, sideload, MTP, touch, pantalla, brillo, vibración, backups/restores y reinicios.
9. Generar una imagen candidata reproducible, comparar payload y hashes, y solo después planear pruebas de instalación con rollback.

## Acciones no realizadas
- No se ha compilado una imagen nueva.
- No se ha escrito ninguna partición del teléfono.
- No se han realizado flash, reboot, wipe, format, erase ni repartition.
- No se han cambiado BoardConfig.mk, recovery.fstab ni los RC en este PR.
