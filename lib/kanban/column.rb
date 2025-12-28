# frozen_string_literal: true

# Kanban Column - Column container for task cards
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
  # A column in the kanban board that contains cards
  class Column < Gtk::Box
    type_register

    # Signal emitted when the column should be deleted
    signal_new('delete-column', GLib::Signal::RUN_LAST, nil, nil)

    # Signal emitted when content was dropped
    signal_new('content-dropped', GLib::Signal::RUN_LAST, nil, nil)

    # Signal emitted when needs saving changes
    signal_new('needs-saving-changed', GLib::Signal::RUN_LAST, nil, nil)

    attr_accessor :needs_saving, :edit_mode

    def initialize
      super(:vertical, 5)

      @cards = []
      @needs_saving = false
      @edit_mode = false

      setup_ui
      setup_signals
    end

    def title
      @title_label.text
    end

    def title=(value)
      @title_label.text = value
    end

    def cards_box
      @cards_box
    end

    def cards
      @cards
    end

    # Serialize column to JSON object
    def to_json_object
      column_data = {}

      @cards.each do |card|
        card_data = {
          'description' => card.description,
          'revealed' => card.revealed? ? 1 : 0
        }
        column_data[card.title] = card_data
      end

      column_data
    end

    def add_card(card)
      @cards_box.append(card)
      @cards << card
      set_needs_saving(true)
    end

    def insert_card(y_position, card)
      row = @cards_box.row_at_y(y_position.to_i)

      if row.nil?
        add_card(card)
        return
      end

      index = row.index
      @cards_box.insert(card, index)
      @cards.insert(index, card)
      set_needs_saving(true)
    end

    def remove_card(card)
      @cards_box.remove(card)
      @cards.delete(card)
      set_needs_saving(true)
    end

    def add_new_card(card_title, description, revealed)
      card = Card.new
      card.title = card_title
      card.description = description
      card.revealed = revealed

      @cards_box.append(card)
      @cards << card

      # Bind needs-saving
      card.signal_connect('needs-saving-changed') do
        set_needs_saving(true)
      end
    end

    def content_dropped
      signal_emit('content-dropped')
    end

    private

    def setup_ui
      self.add_css_class('noback')
      self.width_request = 250
      self.margin_start = 5
      self.margin_end = 5
      self.margin_bottom = 5

      # Header box
      header = Gtk::Box.new(:horizontal)
      header.valign = :center
      header.homogeneous = false

      # Title label (editable)
      @title_label = Gtk::EditableLabel.new('')
      @title_label.valign = :center
      @title_label.add_css_class('heading')
      header.append(@title_label)

      # Add card button
      add_btn = Gtk::Button.new
      add_btn.valign = :center
      add_btn.halign = :end
      add_btn.hexpand = true
      add_btn.tooltip_text = 'Add a new card'
      add_btn.add_css_class('flat')
      add_content = Adw::ButtonContent.new
      add_content.icon_name = 'list-add-symbolic'
      add_btn.child = add_content
      add_btn.signal_connect('clicked') { on_add_card }
      header.append(add_btn)

      # Revealer for edit mode buttons
      @edit_revealer = Gtk::Revealer.new
      @edit_revealer.valign = :center
      @edit_revealer.transition_type = :slide_left

      # Remove button
      remove_btn = Gtk::Button.new
      remove_btn.halign = :end
      remove_btn.valign = :center
      remove_btn.add_css_class('flat')
      remove_content = Adw::ButtonContent.new
      remove_content.icon_name = 'edit-delete-symbolic'
      remove_btn.child = remove_content
      remove_btn.signal_connect('clicked') { on_remove }
      @edit_revealer.child = remove_btn
      header.append(@edit_revealer)

      self.append(header)

      # Scrolled window for cards
      scroll = Gtk::ScrolledWindow.new
      @cards_box = Gtk::ListBox.new
      @cards_box.vexpand = true
      @cards_box.hexpand = true
      @cards_box.margin_start = 2
      @cards_box.margin_top = 2
      @cards_box.margin_end = 2
      @cards_box.margin_bottom = 2
      @cards_box.add_css_class('noback')
      scroll.child = @cards_box
      self.append(scroll)
    end

    def setup_signals
      @title_label.signal_connect('changed') do
        set_needs_saving(true)
        Kanban.save_needed = true if Kanban.initialized
      end

      signal_connect('content-dropped') do
        on_content_dropped
      end
    end

    def on_add_card
      card = Card.new
      card.title = "Activity ##{@cards.length}"

      card.signal_connect('needs-saving-changed') do
        set_needs_saving(true)
      end

      @cards_box.append(card)
      @cards << card
      set_needs_saving(true)
    end

    def on_remove
      signal_emit('delete-column')
    end

    def on_content_dropped
      @cards.each(&:content_dropped)
    end

    def set_needs_saving(value)
      @needs_saving = value
      signal_emit('needs-saving-changed')
    end

    public

    # Update edit mode visibility
    def update_edit_mode(active)
      @edit_mode = active
      @edit_revealer.reveal_child = active
    end
  end
end
