class EncryptSettingsValue < ActiveRecord::Migration[8.1]
  # Reads plaintext values bypassing AR encryption, then re-saves encrypted
  def up
    plain = Class.new(ActiveRecord::Base) { self.table_name = "settings" }

    plain.find_each do |record|
      raw = record[:value]
      next if raw.blank?
      next if raw.start_with?('{"p":') # already encrypted

      encrypted = Setting.type_for_attribute(:value).serialize(raw)
      execute "UPDATE settings SET value = #{quote(encrypted)} WHERE id = #{record.id}"
    end
  rescue ActiveRecord::Encryption::Errors::Configuration => e
    say "Skipping: #{e.message}"
  end

  def down
    Setting.find_each do |s|
      plaintext = s.value
      execute "UPDATE settings SET value = #{quote(plaintext)} WHERE id = #{s.id}"
    end
  end
end
