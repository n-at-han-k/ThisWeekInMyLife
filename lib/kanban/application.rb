# frozen_string_literal: true

# Kanban Application - Main application class
#
# Copyright 2023-2025 zhrexl
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# SPDX-License-Identifier: GPL-3.0-or-later

module Kanban
  # Main application class
  class Application < Adw::Application
    DEVELOPERS = ['zhrexl https://github.com/zhrexl/'].freeze
    ARTISTS = ['Brage Fuglseth'].freeze

    def initialize(application_id, flags)
      super(application_id: application_id, flags: flags)

      signal_connect('activate') { on_activate }
      signal_connect('startup') { on_startup }
    end

    private

    def on_startup
      setup_actions
      setup_accels
    end

    def on_activate
      window = active_window || Window.new(self)

      # Load CSS
      load_css

      window.present
    end

    def load_css
      provider = Gtk::CssProvider.new
      css_path = File.join(__dir__, '..', '..', 'resources', 'stylesheet.css')

      if File.exist?(css_path)
        provider.load_from_path(css_path)
      else
        # Use inline CSS as fallback
        provider.load_from_data(default_css)
      end

      display = Gdk::Display.default
      Gtk::StyleContext.add_provider_for_display(
        display,
        provider,
        Gtk::STYLE_PROVIDER_PRIORITY_APPLICATION
      )
    end

    def default_css
      <<~CSS
        .noback {
            background-color: transparent;
        }

        .noback:drop(active) {
            border: blue;
            box-shadow: none;
        }

        .kanbancard {
            background-color: rgb(252, 228, 134);
        }

        .colorbl {
            color: black;
        }

        .drop-target {
            border-radius: 6px;
            background-color: rgba(252, 228, 134, 0.75);
        }
      CSS
    end

    def setup_actions
      # New column action
      new_action = Gio::SimpleAction.new('new')
      new_action.signal_connect('activate') { on_new_column }
      add_action(new_action)

      # Save action
      save_action = Gio::SimpleAction.new('save')
      save_action.signal_connect('activate') { on_save }
      add_action(save_action)

      # Quit action
      quit_action = Gio::SimpleAction.new('quit')
      quit_action.signal_connect('activate') { on_quit }
      add_action(quit_action)

      # About action
      about_action = Gio::SimpleAction.new('about')
      about_action.signal_connect('activate') { on_about }
      add_action(about_action)
    end

    def setup_accels
      set_accels_for_action('app.quit', ['<primary>q'])
      set_accels_for_action('app.save', ['<primary>s'])
      set_accels_for_action('app.new', ['<primary>n'])
    end

    def on_new_column
      window = active_window
      return unless window.is_a?(Window)

      window.create_column('New Column')
    end

    def on_save
      window = active_window
      return unless window.is_a?(Window)

      window.save_cards
      Kanban.save_needed = false
    end

    def on_quit
      if Kanban.save_needed
        # Let the window handle the close request
        active_window&.close
      else
        quit
      end
    end

    def on_about
      window = active_window

      Adw::AboutWindow.new(
        transient_for: window,
        application_name: 'Schedule',
        application_icon: 'io.github.zhrexl.thisweekinmylife',
        developer_name: 'zhrexl',
        version: Kanban::VERSION,
        developers: DEVELOPERS,
        artists: ARTISTS,
        copyright: "\u00A9 2025 zhrexl"
      ).present
    end
  end
end
