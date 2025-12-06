# drive-selector.yazi

A Yazi plugin for selecting and navigating to Windows drives.

## Requirements

- Windows
- [Yazi](https://github.com/sxyazi/yazi)

## Features

- Automatically detects available drives using `fsutil` or `wmic`
- Caches drive list for 60 seconds to improve performance
- Simple keyboard-driven drive selection

## Installation

Copy this plugin to your Yazi plugins directory.

## Configuration

Add this to your `keymap.toml`(in [mgr] keymap =[...]):

```toml
{ on = [ "g", "<Space>" ], run = "plugin drive-selector", desc = "Select drive" },
```

## Usage

1. Press `g` followed by `<Space>` to open the drive selector
2. Press the lowercase letter corresponding to the drive you want to navigate to (e.g., `c` for `C:\`)
3. The file manager will navigate to the selected drive

## How it works

The plugin uses Windows system commands to detect available drives:

- Primary method: `fsutil fsinfo drives`
- Fallback method: `wmic logicaldisk get name`

Drive information is cached for 60 seconds to avoid repeated system calls.
