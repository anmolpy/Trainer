package com.trainer.core

import java.io.File
import java.io.FileOutputStream
import java.nio.file.Files
import java.nio.file.StandardCopyOption

/** A synced sibling file is atomically renamed only after serialization and writing succeed.
 * java.nio.file is available on Android API 26+, and exercises the same contract in JVM tests.
 * Unsupported atomic moves fail without publishing state or replacing the previous store.
 */
class LocalStore(val file: File) {
    fun load(): TrainerData = if (file.exists()) Backup.decode(file.readBytes()) else TrainerData()
    fun originalBytes(): ByteArray = file.readBytes()
    fun save(data: TrainerData) {
        val bytes = Backup.encode(data).toByteArray()
        val parent = file.absoluteFile.parentFile
        require(parent.isDirectory || parent.mkdirs()) { "Cannot create the storage directory." }
        val temporary = File(parent, file.name + ".new")
        try {
            FileOutputStream(temporary).use { output -> output.write(bytes); output.fd.sync() }
            Files.move(temporary.toPath(), file.toPath(), StandardCopyOption.ATOMIC_MOVE, StandardCopyOption.REPLACE_EXISTING)
        } finally {
            // Only this store's fixed sibling temporary file is eligible for cleanup.
            if (temporary.exists()) temporary.delete()
        }
    }
}
