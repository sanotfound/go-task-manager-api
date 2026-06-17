package appfiles

import (
	"os"
	"path/filepath"
)

func ReadPath(envName, preferredRelativePath, legacyRelativePath string) string {
	if configuredPath := os.Getenv(envName); configuredPath != "" {
		return configuredPath
	}

	preferredPath := filepath.Clean(preferredRelativePath)
	if fileExists(preferredPath) {
		return preferredPath
	}

	legacyPath := filepath.Clean(legacyRelativePath)
	if legacyPath != "." && fileExists(legacyPath) {
		return legacyPath
	}

	return preferredPath
}

func WritePath(envName, preferredRelativePath string) string {
	if configuredPath := os.Getenv(envName); configuredPath != "" {
		return configuredPath
	}

	return filepath.Clean(preferredRelativePath)
}

func EnsureParentDir(path string) error {
	parentDir := filepath.Dir(path)
	if parentDir == "." {
		return nil
	}

	return os.MkdirAll(parentDir, 0755)
}

func fileExists(path string) bool {
	info, err := os.Stat(path)
	return err == nil && !info.IsDir()
}
