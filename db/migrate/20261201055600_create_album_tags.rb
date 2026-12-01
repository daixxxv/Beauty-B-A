class CreateAlbumTags < ActiveRecord::Migration[7.2]
  def change
    create_table :album_tags do |t|
      t.references :album, null: false, foreign_key: true
      t.references :tag, null: false, foreign_key: true

      t.timestamps
    end

    add_index :album_tags, [:album_id, :tag_id], unique: true
  end
end
