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
}
