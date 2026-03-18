class Setting < ApplicationRecord
  encrypts :value, deterministic: false

  validates :key, presence: true, uniqueness: true

  after_commit :clear_cache

  def self.get(key)
    all_cached[key.to_s]
  end

  def self.set(key, value)
    setting = find_or_initialize_by(key: key)
    setting.update!(value: value)
    clear_all_cache
    value
  rescue ActiveRecord::Encryption::Errors::Decryption
    where(key: key).delete_all
    create!(key: key, value: value)
    clear_all_cache
    value
  end

  def self.all_cached
    Rails.cache.fetch("settings/all", expires_in: 5.minutes) do
      all.index_by(&:key).transform_values(&:value)
    end
  rescue ActiveRecord::Encryption::Errors::Configuration,
         ActiveRecord::Encryption::Errors::Decryption
    {}
  end

  def self.clear_all_cache
    Rails.cache.delete("settings/all")
  end

  private

  def clear_cache
    self.class.clear_all_cache
  end
end
