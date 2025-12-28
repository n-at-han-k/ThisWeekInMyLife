# This Week In My Life - Ruby Edition

A Kanban-style task planner application built with Ruby and GTK4/Adwaita.

## Requirements

- Ruby 3.0+
- GTK4 development libraries
- Libadwaita development libraries
- Bundler

### Installing Dependencies

#### Debian/Ubuntu
```bash
sudo apt install ruby ruby-dev libgtk-4-dev libadwaita-1-dev build-essential
```

#### Fedora
```bash
sudo dnf install ruby ruby-devel gtk4-devel libadwaita-devel
```

#### Arch Linux
```bash
sudo pacman -S ruby gtk4 libadwaita
```

## Installation

1. Clone the repository
2. Install Ruby dependencies:

```bash
bundle install
```

## Running

```bash
./bin/thisweekinmylife
```

Or with bundle:

```bash
bundle exec ./bin/thisweekinmylife
```

## Features

- Kanban-style board with customizable columns
- Drag and drop cards between columns
- Task checklists within cards
- Auto-save and load from `~/.thisweekinmylife`
- Modern GNOME/Adwaita styling
- Keyboard shortcuts:
  - `Ctrl+S` - Save
  - `Ctrl+N` - New column
  - `Ctrl+Q` - Quit

## License

GPL-3.0-or-later

Copyright 2023-2025 zhrexl
