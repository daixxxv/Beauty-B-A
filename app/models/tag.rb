class Tag < ApplicationRecord
  has_many :album_tags, dependent: :destroy
  has_many :albums, through: :album_tags

  validates :name, presence: true, uniqueness: true
end
