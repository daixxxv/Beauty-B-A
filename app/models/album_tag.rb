class AlbumTag < ApplicationRecord
  belongs_to :album
  belongs_to :tag

  validates :tag_id, uniqueness: { scope: :album_id }
end
