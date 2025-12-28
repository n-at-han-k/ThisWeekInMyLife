# frozen_string_literal: true

# Kanban Window - Main application window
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
  # Main application window containing the kanban board
  class Window < Adw::ApplicationWindow
    type_register

    WEEKDAYS = %w[Monday Tuesday Wednesday Thursday Friday].freeze

    def initialize(application)
      super(application: application)

      @columns = []

      setup_ui
      setup_close_handler

      # Load UI after idle
      GLib::Idle.add { load_ui }
    end

    def save_cards
      file_path = File.join(Dir.home, Kanban::DATA_FILE)

      data = {}
      @columns.each do |column|
        data[column.title] = column.to_json_object
      end

      begin
        File.write(file_path, JSON.generate(data))
        show_toast('Saved')
        @save_button.sensitive = false
        Kanban.save_needed = false
        true
      rescue StandardError => e
        msg = "Error saving file: #{e.message}"
        warn msg
        show_toast(msg)
        false
      end
    end

    def create_column(title)
      column = Column.new
      column.title = title

      # Set up drop target for cards
      target = Gtk::DropTarget.new(GLib::Type['GObject'], Gdk::DragAction::COPY)
      target.signal_connect('drop') do |_target, value, _x, y|
        on_card_drop(column, value, y)
      end
      column.add_controller(target)

      # Connect delete signal
      column.signal_connect('delete-column') do
        remove_column(column)
      end

      # Bind needs-saving to save button
      column.signal_connect('needs-saving-changed') do
        @save_button.sensitive = true
      end

      # Bind edit mode
      @edit_button.signal_connect('toggled') do
        column.update_edit_mode(@edit_button.active?)
      end

      @main_box.append(column)
      @columns << column

      column
    end

    private

    def setup_ui
      self.title = 'Schedule'
      self.default_width = 800
      self.default_height = 600

      # Toast overlay as main container
      @toast_overlay = Adw::ToastOverlay.new

      # Main vertical box
      main_vbox = Gtk::Box.new(:vertical)

      # Header bar
      header = Gtk::HeaderBar.new
      header.add_css_class('flat')

      # Edit toggle button
      @edit_button = Gtk::ToggleButton.new
      @edit_button.icon_name = 'document-edit-symbolic'
      @edit_button.tooltip_text = 'Toggle Edit Columns Mode'
      header.pack_start(@edit_button)

      # Menu button
      menu_button = Gtk::MenuButton.new
      menu_button.icon_name = 'open-menu-symbolic'
      menu_button.menu_model = create_menu
      header.pack_end(menu_button)

      # Save button
      @save_button = Gtk::Button.new
      @save_button.icon_name = 'document-save-symbolic'
      @save_button.tooltip_text = 'Save'
      @save_button.sensitive = false
      @save_button.signal_connect('clicked') { save_cards }
      header.pack_end(@save_button)

      main_vbox.append(header)

      # Scrolled window for columns
      scroll = Gtk::ScrolledWindow.new

      # Main horizontal box for columns
      @main_box = Gtk::Box.new(:horizontal)
      @main_box.homogeneous = true
      @main_box.margin_start = 5
      @main_box.spacing = 5
      @main_box.margin_end = 5
      @main_box.margin_bottom = 5

      scroll.child = @main_box
      main_vbox.append(scroll)

      @toast_overlay.child = main_vbox
      self.content = @toast_overlay
    end

    def create_menu
      menu = Gio::Menu.new

      section1 = Gio::Menu.new
      section1.append('_New Column', 'app.new')
      section1.append('_Save', 'app.save')
      menu.append_section(nil, section1)

      section2 = Gio::Menu.new
      section2.append('_About', 'app.about')
      menu.append_section(nil, section2)

      menu
    end

    def setup_close_handler
      signal_connect('close-request') do
        save_before_quit
      end
    end

    def save_before_quit
      return false unless @save_button.sensitive?

      dialog = Adw::AlertDialog.new(
        'Save Changes?',
        'Open document contains unsaved changes. Changes which are not saved will be permanently lost.'
      )

      dialog.add_response('cancel', '_Cancel')
      dialog.add_response('discard', '_Discard')
      dialog.add_response('save', '_Save & Quit')

      dialog.set_response_appearance('discard', :destructive)
      dialog.set_response_appearance('save', :suggested)

      dialog.default_response = 'cancel'
      dialog.close_response = 'cancel'

      dialog.signal_connect('response') do |_dialog, response|
        case response
        when 'save'
          save_cards
          Kanban.save_needed = false
          application.quit
        when 'discard'
          Kanban.save_needed = false
          application.quit
        end
      end

      dialog.present(self)
      true
    end

    def load_ui
      file_path = File.join(Dir.home, Kanban::DATA_FILE)

      if load_json(file_path)
        # Loaded successfully
      else
        # Create default columns
        WEEKDAYS.each { |day| create_column(day) }
      end

      Kanban.initialized = true
      false # Don't call again
    end

    def load_json(file_path)
      return false unless File.exist?(file_path)

      begin
        data = JSON.parse(File.read(file_path))

        data.each do |column_name, cards_data|
          column = create_column(column_name)

          cards_data.each do |card_title, card_data|
            description = card_data['description'] || ''
            revealed = card_data['revealed'] == 1

            column.add_new_card(card_title, description, revealed)
          end
        end

        true
      rescue JSON::ParserError => e
        warn "Error parsing JSON: #{e.message}"
        false
      rescue StandardError => e
        warn "Error loading file: #{e.message}"
        false
      end
    end

    def remove_column(column)
      @columns.delete(column)
      @main_box.remove(column)
      @save_button.sensitive = true
    end

    def on_card_drop(column, value, y)
      return false unless value.is_a?(Card)

      column.content_dropped
      column.insert_card(y, value)
      true
    end

    def show_toast(message)
      toast = Adw::Toast.new(message)
      @toast_overlay.add_toast(toast)
    end
  end
end
