require Rails.root.join("app/ruby_ui/base")

RUBY_UI_EXCLUDE = %w[codeblock].freeze

Dir[Rails.root.join("app/ruby_ui/**/*.rb")].sort.each do |file|
  next if file.end_with?("base.rb")
  next if RUBY_UI_EXCLUDE.any? { |name| file.include?("/#{name}/") }
  require file
end
