package dev.fluttermigration.app_data_migration_example

import androidx.test.platform.app.InstrumentationRegistry
import java.io.ByteArrayInputStream
import java.io.EOFException
import java.io.File
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class MigrationRestoreTest {
    @Test
    fun writesTheDeclaredBytesAndPreservesTheInboxOnATruncatedRetry() {
        val context = InstrumentationRegistry.getInstrumentation().targetContext
        val root = File.createTempFile("migration-restore-", ".test", context.noBackupFilesDir)
        check(root.delete() && root.mkdir())
        try {
            val payload = byteArrayOf(4, 5, 6)
            val source = ByteArrayInputStream(payload + byteArrayOf(7))
            restorePayload(source, payload.size.toLong(), root)

            val inbox = File(root, "app_data_migration")
            val published = File(inbox, "payload.zip")
            assertEquals(7, source.read())
            assertArrayEquals(payload, published.readBytes())

            assertThrows(EOFException::class.java) {
                restorePayload(ByteArrayInputStream(byteArrayOf(8)), 2, root)
            }
            assertArrayEquals(payload, published.readBytes())
            assertEquals(listOf("payload.zip"), inbox.list()?.toList())

            val replacement = byteArrayOf(9, 10)
            restorePayload(ByteArrayInputStream(replacement), replacement.size.toLong(), root)
            assertArrayEquals(replacement, published.readBytes())
        } finally {
            root.deleteRecursively()
        }
    }
}
