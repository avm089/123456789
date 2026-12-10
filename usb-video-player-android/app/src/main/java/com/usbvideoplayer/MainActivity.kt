package com.usbvideoplayer

import android.net.Uri
import android.os.Bundle
import android.content.BroadcastReceiver
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.os.Build
import android.util.Size
import androidx.compose.foundation.Image
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import android.provider.DocumentsContract
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.compose.BackHandler
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.Folder
import androidx.compose.material.icons.filled.Movie
import androidx.compose.material.icons.filled.Usb
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.documentfile.provider.DocumentFile
import androidx.media3.common.MediaItem
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.PlayerView
import androidx.compose.ui.viewinterop.AndroidView
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.util.Locale

private data class VideoEntry(val name: String, val uri: Uri, val size: Long, val folder: String, val mime: String?, val durationMs: Long, val isImage: Boolean = false)
private data class FolderEntry(val name: String, val videos: List<VideoEntry>) { val size get() = videos.sumOf { it.size } }

class MainActivity : ComponentActivity() {
    private val chooseUsb = registerForActivityResult(ActivityResultContracts.OpenDocumentTree()) { uri ->
        if (uri != null) {
            contentResolver.takePersistableUriPermission(uri, android.content.Intent.FLAG_GRANT_READ_URI_PERMISSION or android.content.Intent.FLAG_GRANT_WRITE_URI_PERMISSION)
            setContent { UsbApp(uri, onChoose = { launchUsbPicker() }) }
        }
    }
    private fun launchUsbPicker() { chooseUsb.launch(null) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val saved = getSharedPreferences("usb", MODE_PRIVATE).getString("tree", null)?.let(Uri::parse)
        setContent { UsbApp(saved, onChoose = { chooseUsb.launch(null) }) }
    }
}

@Composable
private fun UsbApp(initialUri: Uri?, onChoose: () -> Unit = {}) {
    val context = LocalContext.current
    val prefs = context.getSharedPreferences("usb", android.content.Context.MODE_PRIVATE)
    var treeUri by remember { mutableStateOf(initialUri ?: prefs.getString("tree", null)?.let(Uri::parse)) }
    var folders by remember { mutableStateOf<List<FolderEntry>>(emptyList()) }
    var currentFolder by remember { mutableStateOf<FolderEntry?>(null) }
    var playing by remember { mutableStateOf<VideoEntry?>(null) }
    var viewingImage by remember { mutableStateOf<VideoEntry?>(null) }
    // Keep list scroll position while the player screen temporarily replaces the list.
    val mediaListState = rememberLazyListState()
    var loading by remember { mutableStateOf(false) }
    var usbReady by remember { mutableStateOf(treeUri != null) }
    val scope = rememberCoroutineScope()
    fun scan(uri: Uri) {
        loading = true
        scope.launch {
            val result = withContext(Dispatchers.IO) { scanUsb(context, uri) }
            folders = result
            loading = false
        }
    }
    LaunchedEffect(treeUri) {
        treeUri?.let {
            prefs.edit().putString("tree", it.toString()).apply()
            usbReady = true
            scan(it)
        } ?: run { usbReady = false }
    }
    DisposableEffect(treeUri) {
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_MEDIA_MOUNTED)
            addAction(Intent.ACTION_MEDIA_UNMOUNTED)
            addAction(Intent.ACTION_MEDIA_EJECT)
            addAction(Intent.ACTION_MEDIA_REMOVED)
            addAction(Intent.ACTION_MEDIA_BAD_REMOVAL)
            addDataScheme("file")
        }
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: android.content.Context?, intent: Intent?) {
                when (intent?.action) {
                    Intent.ACTION_MEDIA_MOUNTED -> {
                        val saved = prefs.getString("tree", null)?.let(Uri::parse)
                        if (saved != null) {
                            treeUri = saved
                            usbReady = true
                            scan(saved)
                        }
                    }
                    Intent.ACTION_MEDIA_EJECT, Intent.ACTION_MEDIA_UNMOUNTED,
                    Intent.ACTION_MEDIA_REMOVED, Intent.ACTION_MEDIA_BAD_REMOVAL -> {
                        usbReady = false
                        loading = false
                        playing = null
                        currentFolder = null
                        folders = emptyList()
                    }
                }
            }
        }
        if (Build.VERSION.SDK_INT >= 33) context.registerReceiver(receiver, filter, android.content.Context.RECEIVER_NOT_EXPORTED)
        else context.registerReceiver(receiver, filter)
        onDispose { try { context.unregisterReceiver(receiver) } catch (_: Exception) {} }
    }
    BackHandler(playing != null || viewingImage != null || currentFolder != null) {
        if (playing != null) playing = null else if (viewingImage != null) viewingImage = null else currentFolder = null
    }
    MaterialTheme(colorScheme = lightColorScheme(primary = Color(0xFF315EDE), background = Color(0xFFF6F7F9), surface = Color.White)) {
        Surface(Modifier.fillMaxSize(), color = Color(0xFFF6F7F9)) {
            when {
                playing != null -> VideoPlayerScreen(playing!!, onBack = { playing = null })
                viewingImage != null -> ImageViewerScreen(viewingImage!!, onBack = { viewingImage = null })
                else -> Column(Modifier.fillMaxSize()) {
                    Row(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 18.dp), verticalAlignment = Alignment.CenterVertically) {
                        if (currentFolder != null) IconButton(onClick = { currentFolder = null }) { Icon(Icons.Default.ArrowBack, "返回") }
                        Column(Modifier.weight(1f)) {
                            Text(if (currentFolder == null) "本地视频" else currentFolder!!.name, fontSize = 24.sp, fontWeight = FontWeight.Bold, color = Color(0xFF17191D))
                            Text(if (treeUri == null) "连接 U 盘后读取视频" else "${formatSize(folders.sumOf { it.size })}  共${folders.sumOf { it.videos.size }}个视频", color = Color.Gray, fontSize = 13.sp)
                        }
                        TextButton(onClick = onChoose) { Icon(Icons.Default.Usb, null); Spacer(Modifier.width(5.dp)); Text("选择U盘") }
                    }
                    if (treeUri == null || !usbReady) {
                        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                                Icon(Icons.Default.Usb, null, Modifier.size(64.dp), tint = Color(0xFF8B98AA))
                                Spacer(Modifier.height(12.dp))
                                Text("请先连接 U 盘", fontSize = 18.sp, fontWeight = FontWeight.SemiBold)
                                Text("点击下方按钮授权读取 U 盘视频", color = Color.Gray, fontSize = 13.sp)
                                Spacer(Modifier.height(18.dp))
                                Button(onClick = onChoose) { Text("读取U盘") }
                            }
                        }
                    } else if (loading) {
                        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { CircularProgressIndicator() }
                    } else {
                        val visible = currentFolder?.videos ?: folders.flatMap { it.videos }
                        if (currentFolder == null) {
                            if (folders.isEmpty()) EmptyState("U盘中没有找到视频")
                            else LazyVerticalGrid(columns = GridCells.Fixed(3), contentPadding = PaddingValues(16.dp), horizontalArrangement = Arrangement.spacedBy(12.dp), verticalArrangement = Arrangement.spacedBy(18.dp)) {
                                items(folders) { folder ->
                                    Column(Modifier.clickable { currentFolder = folder }) {
                                        Box(Modifier.fillMaxWidth().aspectRatio(1f).clip(RoundedCornerShape(14.dp)).background(Color(0xFFE2E8F4)), contentAlignment = Alignment.Center) {
                                            if (folder.videos.isNotEmpty()) MediaThumb(folder.videos.first(), Modifier.fillMaxSize()) else Icon(Icons.Default.Folder, null, Modifier.size(58.dp), tint = Color(0xFF5274B8))
                                            Text("共${folder.videos.size}个", Modifier.align(Alignment.BottomEnd).padding(6.dp).background(Color(0x99000000), RoundedCornerShape(6.dp)).padding(horizontal = 6.dp, vertical = 3.dp), color = Color.White, fontSize = 10.sp)
                                        }
                                        Text(folder.name, Modifier.padding(top = 7.dp), maxLines = 1, overflow = TextOverflow.Ellipsis, fontWeight = FontWeight.Medium, fontSize = 13.sp)
                                    }
                                }
                            }
                        } else {
                            LazyColumn(state = mediaListState, contentPadding = PaddingValues(horizontal = 16.dp, vertical = 8.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                                items(visible) { video ->
                                    Row(Modifier.fillMaxWidth().clip(RoundedCornerShape(12.dp)).background(Color.White).clickable { if (video.isImage) viewingImage = video else playing = video }.padding(10.dp), verticalAlignment = Alignment.CenterVertically) {
                                        MediaThumb(video, Modifier.size(112.dp, 78.dp).clip(RoundedCornerShape(9.dp)))
                                        Spacer(Modifier.width(12.dp))
                                        Column(Modifier.weight(1f)) {
                                            Text(video.name, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, maxLines = 2, overflow = TextOverflow.Ellipsis)
                                            Spacer(Modifier.height(5.dp))
                                            Text("${if (video.isImage) "图片" else formatDuration(video.durationMs)}  ·  ${formatSize(video.size)}", fontSize = 12.sp, color = Color.Gray)
                                            Text(video.folder, fontSize = 11.sp, color = Color.Gray, maxLines = 1)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun MediaThumb(video: VideoEntry, modifier: Modifier = Modifier) {
    val context = LocalContext.current
    var bitmap by remember(video.uri) { mutableStateOf<Bitmap?>(null) }
    LaunchedEffect(video.uri) {
        bitmap = withContext(Dispatchers.IO) {
            if (video.isImage) {
                runCatching {
                    val options = BitmapFactory.Options().apply { inSampleSize = 4 }
                    context.contentResolver.openInputStream(video.uri)?.use { BitmapFactory.decodeStream(it, null, options) }
                }.getOrNull()
            } else {
                val providerThumbnail = if (Build.VERSION.SDK_INT >= 29) {
                    runCatching { context.contentResolver.loadThumbnail(video.uri, Size(480, 320), null) }.getOrNull()
                } else null
                providerThumbnail ?: runCatching {
                    MediaMetadataRetriever().run {
                        try { setDataSource(context, video.uri); getFrameAtTime(1_000_000, MediaMetadataRetriever.OPTION_CLOSEST_SYNC) }
                        finally { release() }
                    }
                }.getOrNull()
            }
        }
    }
    Box(modifier.background(Color(0xFFE1E6EF)), contentAlignment = Alignment.Center) {
        if (bitmap != null) Image(bitmap!!.asImageBitmap(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Crop)
        else Icon(Icons.Default.Movie, null, Modifier.size(34.dp), tint = Color(0xFF75839A))
    }
}

@Composable
private fun ImageViewerScreen(file: VideoEntry, onBack: () -> Unit) {
    val context = LocalContext.current
    var bitmap by remember(file.uri) { mutableStateOf<Bitmap?>(null) }
    LaunchedEffect(file.uri) {
        bitmap = withContext(Dispatchers.IO) {
            runCatching {
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                context.contentResolver.openInputStream(file.uri)?.use { BitmapFactory.decodeStream(it, null, bounds) }
                var sample = 1
                while (bounds.outWidth / sample > 2400 || bounds.outHeight / sample > 2400) sample *= 2
                val options = BitmapFactory.Options().apply { inSampleSize = sample }
                context.contentResolver.openInputStream(file.uri)?.use { BitmapFactory.decodeStream(it, null, options) }
            }.getOrNull()
        }
    }
    Column(Modifier.fillMaxSize().background(Color.Black)) {
        Row(Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, "返回", tint = Color.White) }
            Text(file.name, color = Color.White, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
            if (bitmap != null) Image(bitmap!!.asImageBitmap(), null, Modifier.fillMaxSize(), contentScale = ContentScale.Fit)
            else CircularProgressIndicator(color = Color.White)
        }
    }
}
@Composable private fun EmptyState(message: String) { Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) { Text(message, color = Color.Gray) } }

private fun scanUsb(context: android.content.Context, uri: Uri): List<FolderEntry> {
    val root = DocumentFile.fromTreeUri(context, uri) ?: return emptyList()
    val result = mutableListOf<FolderEntry>()
    val rootVideos = mutableListOf<VideoEntry>()
    fun walk(dir: DocumentFile, path: String, depth: Int) {
        if (depth > 12) return
        dir.listFiles().forEach { file ->
            if (file.isDirectory) walk(file, if (path.isEmpty()) file.name ?: "文件夹" else "$path/${file.name}", depth + 1)
            else if (file.isFile && (isVideo(file.name, file.type) || isImage(file.name, file.type))) {
                val image = isImage(file.name, file.type)
                val v = VideoEntry(file.name ?: "未命名文件", file.uri, file.length(), path.ifEmpty { "U盘根目录" }, file.type, 0L, image)
                if (path.isEmpty()) rootVideos.add(v)
                else {
                    val top = path.substringBefore("/")
                    val existing = result.indexOfFirst { it.name == top }
                    if (existing >= 0) result[existing] = result[existing].copy(videos = result[existing].videos + v)
                    else result.add(FolderEntry(top, listOf(v)))
                }
            }
        }
    }
    walk(root, "", 0)
    if (rootVideos.isNotEmpty()) result.add(0, FolderEntry("U盘根目录", rootVideos))
    return result.sortedBy { it.name.lowercase(Locale.getDefault()) }
}
private fun isVideo(name: String?, mime: String?): Boolean {
    if (mime?.startsWith("video/") == true) return true
    return listOf(".mp4", ".mkv", ".mov", ".avi", ".wmv", ".flv", ".webm", ".m4v", ".3gp", ".ts").any { name?.lowercase(Locale.ROOT)?.endsWith(it) == true }
}
private fun isImage(name: String?, mime: String?): Boolean {
    if (mime?.startsWith("image/") == true) return true
    return listOf(".jpg", ".jpeg", ".png", ".webp", ".gif", ".bmp", ".heic", ".heif").any { name?.lowercase(Locale.ROOT)?.endsWith(it) == true }
}
private fun formatDuration(ms: Long): String { val total = ms / 1000; return String.format(Locale.getDefault(), "%02d:%02d", total / 60, total % 60) }
private fun formatSize(bytes: Long): String = when {
    bytes >= 1024L*1024*1024 -> String.format(Locale.getDefault(), "%.2fGB", bytes / (1024.0*1024*1024))
    bytes >= 1024L*1024 -> String.format(Locale.getDefault(), "%.1fMB", bytes / (1024.0*1024))
    else -> "${bytes / 1024}KB"
}

@Composable
private fun VideoPlayerScreen(video: VideoEntry, onBack: () -> Unit) {
    val context = LocalContext.current
    val player = remember(video.uri) { ExoPlayer.Builder(context).build().apply { setMediaItem(MediaItem.fromUri(video.uri)); prepare(); playWhenReady = true } }
    DisposableEffect(player) { onDispose { player.release() } }
    Column(Modifier.fillMaxSize().background(Color.Black)) {
        Row(Modifier.fillMaxWidth().padding(8.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onBack) { Icon(Icons.Default.ArrowBack, "返回", tint = Color.White) }
            Text(video.name, color = Color.White, maxLines = 1, overflow = TextOverflow.Ellipsis)
        }
        AndroidView(factory = { ctx -> PlayerView(ctx).apply { this.player = player; useController = true } }, modifier = Modifier.fillMaxWidth().weight(1f))
    }
}
