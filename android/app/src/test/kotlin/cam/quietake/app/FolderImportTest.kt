package cam.quietake.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class FolderImportTest {
    @Test
    fun aNamedDocumentKeepsItsName() {
        assertEquals(
            mapOf("id" to "primary:DCIM/a.jpg", "name" to "Holiday.jpg"),
            FolderImport.entry("primary:DCIM/a.jpg", "Holiday.jpg"),
        )
    }

    /** Dart rejects the whole listing on a missing name, so one bad document must not reach it. */
    @Test
    fun aDocumentWithoutANameIsNamedAfterItsId() {
        assertEquals(
            mapOf("id" to "primary:DCIM/a.jpg", "name" to "a.jpg"),
            FolderImport.entry("primary:DCIM/a.jpg", null),
        )
    }

    @Test
    fun aDocumentWithoutAnIdIsLeftOut() {
        assertNull(FolderImport.entry(null, "a.jpg"))
    }

    /** The list is cut at the Dart limit, so files the import ignores must not use it up. */
    @Test
    fun aFileTheImportCannotReadIsLeftOut() {
        assertNull(FolderImport.entry("primary:DCIM/a.dng", "a.dng"))
        assertNull(FolderImport.entry("msf:45", null))
    }

    /** Some providers use IDs that say nothing about the file, such as "msf:45". */
    @Test
    fun theTypeComesFromTheNameNotTheId() {
        assertEquals(
            mapOf("id" to "msf:45", "name" to "Holiday.JPG"),
            FolderImport.entry("msf:45", "Holiday.JPG"),
        )
        assertEquals("jpg", FolderImport.supportedType("Holiday.JPG"))
        assertNull(FolderImport.supportedType("msf:45"))
    }
}
