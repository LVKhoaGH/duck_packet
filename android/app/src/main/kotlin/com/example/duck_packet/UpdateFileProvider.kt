package com.example.duck_packet

import androidx.core.content.FileProvider

/** Subclass riêng để không đụng FileProvider của plugin khác khi gộp manifest. */
class UpdateFileProvider : FileProvider()
