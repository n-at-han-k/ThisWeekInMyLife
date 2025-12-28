# frozen_string_literal: true

require 'rake'

desc 'Run the application'
task :run do
  exec 'ruby bin/thisweekinmylife'
end

desc 'Install dependencies'
task :setup do
  sh 'bundle install'
end

desc 'Check Ruby syntax'
task :check do
  Dir.glob('lib/**/*.rb').each do |file|
    sh "ruby -c #{file}"
  end
  sh 'ruby -c bin/thisweekinmylife'
end

task default: :run
