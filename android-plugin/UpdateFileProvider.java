package com.gymdata.app;

import androidx.core.content.FileProvider;

/** Separate FileProvider so the installer can read the downloaded update APK. */
public class UpdateFileProvider extends FileProvider {
}
