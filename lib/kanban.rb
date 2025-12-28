# frozen_string_literal: true

# This Week In My Life - A Kanban-style task planner
#
# Copyright 2023-2025 zhrexl
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
#
# SPDX-License-Identifier: GPL-3.0-or-later

require 'gtk4'
require 'adwaita'
require 'json'

# Load Adwaita into the Adw namespace
Adw = Adwaita if defined?(Adwaita) && !defined?(Adw)

module Kanban
  VERSION = '0.0.6'
  APP_ID = 'io.github.zhrexl.thisweekinmylife'
  DATA_FILE = '.thisweekinmylife'

  class << self
    attr_accessor :save_needed, :initialized
  end

  self.save_needed = false
  self.initialized = false
end

require_relative 'kanban/serializer'
require_relative 'kanban/card'
require_relative 'kanban/column'
require_relative 'kanban/window'
require_relative 'kanban/application'
