# frozen_string_literal: true

# Kanban Serializer - Handles serialization of task descriptions with checkboxes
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
  # Represents an anchor point for a task checkbox in the text
  class Anchor
    attr_accessor :offset, :title, :active

    def initialize(offset:, title:, active:)
      @offset = offset
      @title = title
      @active = active
    end
  end

  # Contains unserialized content: text and anchors
  class UnserializedContent
    attr_accessor :text, :anchors

    def initialize(text:, anchors:)
      @text = text
      @anchors = anchors
    end
  end

  # Serializer module for handling task descriptions with embedded checkboxes
  module Serializer
    TASK_TEMPLATE = '<task status='
    DONE_STATUS = 'done'
    PROGRESS_STATUS = 'progress'
    TITLE_XML = ' title="'
    END_TITLE = '"/>'

    class << self
      # Serialize a GtkTextBuffer to a string with task markup
      # @param buffer [Gtk::TextBuffer] The text buffer to serialize
      # @return [String] Serialized content with task markup
      def serialize_buffer(buffer)
        result = String.new
        start_iter = buffer.start_iter
        end_iter = buffer.end_iter

        pos0 = start_iter.dup

        loop do
          pos1 = pos0.dup
          anchor = nil

          # Find the next child anchor
          loop do
            anchor = pos1.child_anchor
            break if anchor

            not_end = pos1.forward_char
            break unless not_end
          end

          # Get text between pos0 and pos1
          text = buffer.get_text(pos0, pos1, false)
          result << text

          break if pos1.compare(end_iter) >= 0 && anchor.nil?

          pos0 = pos1.dup

          next unless anchor

          # Get widgets from anchor and serialize their state
          widgets = anchor.widgets
          widgets.each do |widget|
            is_checked = false
            task_label = ''

            # Traverse children to find checkbox and label
            child = widget.first_child
            while child
              if child.is_a?(Gtk::CheckButton)
                is_checked = child.active?
              elsif child.is_a?(Gtk::EditableLabel) || child.is_a?(Gtk::Entry)
                task_label = child.text
              end
              child = child.next_sibling
            end

            # Build the task XML
            result << TASK_TEMPLATE
            result << (is_checked ? DONE_STATUS : PROGRESS_STATUS)
            result << TITLE_XML
            result << task_label
            result << END_TITLE
          end

          break unless pos0.forward_char
        end

        result
      end

      # Deserialize a string with task markup back to content and anchors
      # @param description [String] The serialized description
      # @return [UnserializedContent, nil] The unserialized content, or nil if empty
      def unserialize_buffer(description)
        return nil if description.nil? || description.empty?

        text = String.new
        anchors = []
        dataptr = 0
        dsc_len = description.length

        while dsc_len > 0
          # Find next task tag
          task_pos = description.index(TASK_TEMPLATE, dataptr)

          if task_pos.nil?
            # No more tasks, copy remaining text
            text << description[dataptr..]
            break
          else
            # Copy text before task
            text << description[dataptr...task_pos]
          end

          # Parse the task
          task_start = task_pos + TASK_TEMPLATE.length
          title_pos = description.index(TITLE_XML, task_start)

          if title_pos.nil?
            warn 'Corrupted file: missing title attribute'
            break
          end

          # Check if status is "done"
          status_text = description[task_start...title_pos]
          is_done = status_text.include?(DONE_STATUS)

          # Extract title
          title_start = title_pos + TITLE_XML.length
          end_pos = description.index(END_TITLE, title_start)

          if end_pos.nil?
            warn 'Corrupted JSON: missing end of title'
            break
          end

          title = description[title_start...end_pos]

          # Create anchor
          anchor = Anchor.new(
            offset: text.length,
            title: title,
            active: is_done
          )
          anchors << anchor

          # Move past the task markup
          next_pos = end_pos + END_TITLE.length
          dsc_len -= (next_pos - dataptr)
          dataptr = next_pos
        end

        UnserializedContent.new(text: text, anchors: anchors)
      end
    end
  end
end
