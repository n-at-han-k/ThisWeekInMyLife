# frozen_string_literal: true

# Kanban Card - Individual task card component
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
  # A card representing a single task/activity in the kanban board
  class Card < Gtk::ListBoxRow
    type_register

    # Signal emitted when the card needs saving
    signal_new('needs-saving-changed', GLib::Signal::RUN_LAST, nil, nil)

    attr_accessor :needs_saving

    def initialize
      super()

      @needs_saving = false
      @description_changed_blocked = false

      setup_ui
      setup_drag_and_drop
      setup_signals
    end

    def title
      @title_entry.text
    end

    def title=(value)
      @title_entry.text = value
    end

    def revealed?
      @revealer.reveal_child?
    end

    def revealed=(value)
      @revealer.reveal_child = value

      if value
        @reveal_button_content.icon_name = 'go-up-symbolic'
        @title_entry.can_target = true
        @title_entry.can_focus = true
      else
        @reveal_button_content.icon_name = 'go-down-symbolic'
        @title_entry.can_target = false
        @title_entry.can_focus = false
      end
    end

    def description
      Serializer.serialize_buffer(@description_view.buffer)
    end

    def description=(value)
      return if value.nil? || value.empty?

      buffer = @description_view.buffer

      # Block changed signal to avoid unnecessary unsaved flag
      @description_changed_blocked = true

      content = Serializer.unserialize_buffer(value)
      return unless content

      # Set text
      buffer.text = content.text

      # Insert task checkboxes
      iter = buffer.end_iter
      content.anchors.each_with_index do |anchor, i|
        iter.offset = anchor.offset + i
        create_task(@description_view, iter, anchor.title, anchor.active)
      end

      @description_changed_blocked = false
    end

    def content_dropped
      @drop_revealer.reveal_child = false
    end

    private

    def setup_ui
      self.margin_bottom = 10
      self.activatable = false
      self.selectable = false

      # Main handler for drag
      @handler_drag = Gtk::Box.new(:vertical)
      @handler_drag.hexpand = true

      # Drop revealer
      @drop_revealer = Gtk::Revealer.new
      drop_bin = Adw::Bin.new
      drop_bin.height_request = 50
      drop_bin.margin_bottom = 15
      drop_bin.add_css_class('drop-target')
      drop_bin.add_css_class('drop-area')
      @drop_revealer.child = drop_bin
      @handler_drag.append(@drop_revealer)

      # Card box
      card_box = Gtk::Box.new(:vertical)
      card_box.hexpand = true
      card_box.add_css_class('card')
      card_box.add_css_class('kanbancard')
      card_box.add_css_class('colorbl')

      # Header box with title and buttons
      header_box = Gtk::Box.new(:horizontal)
      header_box.hexpand = true

      # Title entry
      @title_entry = Gtk::Entry.new
      @title_entry.hexpand = true
      @title_entry.can_target = false
      @title_entry.can_focus = false
      @title_entry.add_css_class('noback')
      header_box.append(@title_entry)

      # Reveal button
      reveal_button = Gtk::Button.new
      reveal_button.halign = :end
      reveal_button.margin_top = 10
      reveal_button.margin_bottom = 10
      reveal_button.add_css_class('flat')
      @reveal_button_content = Adw::ButtonContent.new
      @reveal_button_content.icon_name = 'go-down-symbolic'
      reveal_button.child = @reveal_button_content
      reveal_button.signal_connect('clicked') { toggle_reveal }
      header_box.append(reveal_button)

      # Delete button
      delete_button = Gtk::Button.new
      delete_button.halign = :end
      delete_button.margin_end = 5
      delete_button.margin_top = 10
      delete_button.margin_bottom = 10
      delete_button.add_css_class('flat')
      delete_content = Adw::ButtonContent.new
      delete_content.icon_name = 'edit-delete-symbolic'
      delete_button.child = delete_content
      delete_button.signal_connect('clicked') { on_delete }
      header_box.append(delete_button)

      card_box.append(header_box)

      # Revealer for description
      @revealer = Gtk::Revealer.new
      revealer_content = Gtk::Box.new(:vertical)
      revealer_content.vexpand_set = true
      revealer_content.height_request = 150

      # Separator
      revealer_content.append(Gtk::Separator.new(:horizontal))

      # Scrolled window for description
      scroll = Gtk::ScrolledWindow.new
      @description_view = Gtk::TextView.new
      @description_view.vexpand = true
      @description_view.margin_start = 5
      @description_view.margin_top = 5
      @description_view.margin_end = 5
      @description_view.margin_bottom = 5
      @description_view.wrap_mode = :word_char
      @description_view.add_css_class('noback')
      @description_view.add_css_class('colorbl')
      scroll.child = @description_view
      revealer_content.append(scroll)

      # Button box for adding checkboxes
      button_box = Gtk::Box.new(:horizontal, 5)
      button_box.halign = :end
      button_box.margin_end = 5
      button_box.margin_bottom = 5

      add_checkbox_btn = Gtk::Button.new
      add_checkbox_btn.icon_name = 'view-list-symbolic'
      add_checkbox_btn.add_css_class('flat')
      add_checkbox_btn.signal_connect('clicked') { insert_checkbox }
      button_box.append(add_checkbox_btn)

      revealer_content.append(button_box)
      @revealer.child = revealer_content

      card_box.append(@revealer)
      @handler_drag.append(card_box)
      self.child = @handler_drag
    end

    def setup_drag_and_drop
      # Drag source
      source = Gtk::DragSource.new
      source.signal_connect('drag-begin') do |_source, drag|
        on_drag_begin(drag)
      end
      source.signal_connect('prepare') do |_source, _x, _y|
        on_drag_prepare
      end
      @handler_drag.add_controller(source)

      # Drop motion controller
      motion = Gtk::DropControllerMotion.new
      motion.signal_connect('enter') { @drop_revealer.reveal_child = true }
      motion.signal_connect('leave') { @drop_revealer.reveal_child = false }
      @handler_drag.add_controller(motion)
    end

    def setup_signals
      # Description changed
      @description_view.buffer.signal_connect('changed') do
        on_description_changed
      end

      # Title changed
      @title_entry.signal_connect('changed') do
        on_title_changed
      end
    end

    def toggle_reveal
      self.revealed = !revealed?
    end

    def on_delete
      # Find parent column and remove this card
      widget = parent
      while widget
        if widget.is_a?(Gtk::ListBox)
          list_box = widget
          column_widget = list_box.parent&.parent
          if column_widget.is_a?(Kanban::Column)
            mark_needs_saving
            Kanban.save_needed = true
            column_widget.remove_card(self)
            return
          end
        end
        widget = widget.parent
      end
    end

    def on_description_changed
      return if @description_changed_blocked

      mark_needs_saving
      Kanban.save_needed = true if Kanban.initialized
    end

    def on_title_changed
      mark_needs_saving
      Kanban.save_needed = true if Kanban.initialized
    end

    def mark_needs_saving
      @needs_saving = true
      signal_emit('needs-saving-changed')
    end

    def insert_checkbox
      buffer = @description_view.buffer
      buffer.insert_at_cursor("\n")

      mark = buffer.get_mark('insert')
      iter = buffer.get_iter_at_mark(mark)

      create_task(@description_view, iter, 'Task #', false)
    end

    def create_task(text_view, iter, title, active)
      buffer = text_view.buffer
      anchor = buffer.create_child_anchor(iter)

      box = Gtk::Box.new(:horizontal, 5)
      box.margin_start = 5

      check = Gtk::CheckButton.new
      check.active = active

      label = Gtk::EditableLabel.new(title)

      box.append(check)
      box.append(label)

      text_view.add_child_at_anchor(box, anchor)
    end

    def on_drag_begin(drag)
      # Create paintable snapshot
      paintable = Gtk::WidgetPaintable.new(self)
      current_image = paintable.current_image

      source = @handler_drag.first_controller
      source.icon = current_image if source.is_a?(Gtk::DragSource)

      # Remove from parent column
      widget = parent
      while widget
        if widget.is_a?(Gtk::ListBox)
          list_box = widget
          column_widget = list_box.parent&.parent
          if column_widget.is_a?(Kanban::Column)
            column_widget.remove_card(self)
            break
          end
        end
        widget = widget.parent
      end
    end

    def on_drag_prepare
      Gdk::ContentProvider.new_for_value(self)
    end
  end
end
