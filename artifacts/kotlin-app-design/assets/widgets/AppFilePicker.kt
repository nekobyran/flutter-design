package com.example.kotlindesign.widgets

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.material3.Button
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier

/**
 * Standard single-document picker backed by Android's Storage Access Framework.
 *
 * Pass localized [label] text from the host application. The selected [Uri] is
 * returned without copying or decoding the document. If the URI must survive a
 * restart, call [persistDocumentReadPermission] explicitly after selection.
 */
@Composable
fun AppFilePickerButton(
    label: String,
    onFileSelected: (Uri) -> Unit,
    modifier: Modifier = Modifier,
    mimeTypes: Array<String> = arrayOf("*/*"),
    enabled: Boolean = true,
) {
    val launcher = rememberLauncherForActivityResult(
        contract = ActivityResultContracts.OpenDocument(),
        onResult = { uri ->
            if (uri != null) {
                onFileSelected(uri)
            }
        },
    )

    Button(
        onClick = { launcher.launch(mimeTypes) },
        modifier = modifier,
        enabled = enabled,
    ) {
        androidx.compose.material3.Text(label)
    }
}

/**
 * Persists read access for a URI returned by [ActivityResultContracts.OpenDocument].
 * The provider must have granted persistable URI permission; otherwise Android
 * reports the contract violation to the caller.
 */
fun persistDocumentReadPermission(context: Context, uri: Uri) {
    context.contentResolver.takePersistableUriPermission(
        uri,
        Intent.FLAG_GRANT_READ_URI_PERMISSION,
    )
}
