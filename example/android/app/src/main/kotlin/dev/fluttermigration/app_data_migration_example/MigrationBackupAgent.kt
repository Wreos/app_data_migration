package dev.fluttermigration.app_data_migration_example

import android.app.backup.BackupAgent
import android.app.backup.BackupDataInput
import android.app.backup.BackupDataOutput
import android.app.backup.FullRestoreDataInput
import android.os.ParcelFileDescriptor
import android.system.ErrnoException
import android.system.Os
import java.io.EOFException
import java.io.File
import java.io.IOException
import java.io.InputStream

/** Receives the staged iOS archive without modifying the Android export. */
class MigrationBackupAgent : BackupAgent() {
    override fun onBackup(
        oldState: ParcelFileDescriptor?,
        data: BackupDataOutput?,
        newState: ParcelFileDescriptor?
    ) = Unit

    override fun onRestore(
        data: BackupDataInput?,
        appVersionCode: Int,
        newState: ParcelFileDescriptor?
    ) = Unit

    override fun onRestoreFile(input: FullRestoreDataInput) {
        val isIosTransfer = input.transportFlags and FLAG_CROSS_PLATFORM_DATA_TRANSFER_IOS != 0
        val exportPath = File(filesDir, "migration/payload.zip")
        if (!isIosTransfer || input.destination.canonicalFile != exportPath.canonicalFile) {
            super.onRestoreFile(input)
            return
        }

        if (input.type != TYPE_FILE || input.size <= 0) {
            throw IOException("Expected a non-empty migration archive.")
        }
        val descriptor = ParcelFileDescriptor.dup(input.data.fileDescriptor)
        ParcelFileDescriptor.AutoCloseInputStream(descriptor).use { stream ->
            restorePayload(stream, input.size, noBackupFilesDir)
        }
    }
}

internal fun restorePayload(input: InputStream, size: Long, noBackupDirectory: File) {
    require(size > 0)
    val inbox = File(noBackupDirectory, "app_data_migration")
    if (!inbox.isDirectory && !inbox.mkdirs() && !inbox.isDirectory) {
        throw IOException("Could not create the migration inbox.")
    }
    val staging = File.createTempFile("incoming-", ".zip", inbox)
    try {
        staging.outputStream().use { output ->
            var remaining = size
            val bytes = ByteArray(DEFAULT_BUFFER_SIZE)
            while (remaining > 0) {
                val count = input.read(bytes, 0, minOf(remaining, bytes.size.toLong()).toInt())
                if (count < 0) throw EOFException("The migration archive ended early.")
                output.write(bytes, 0, count)
                remaining -= count
            }
            output.fd.sync()
        }
        try {
            Os.rename(staging.path, File(inbox, "payload.zip").path)
        } catch (error: ErrnoException) {
            throw IOException("Could not commit the migration archive.", error)
        }
    } finally {
        staging.delete()
    }
}
