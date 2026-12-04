class AlbumsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_album, only: %i[show update destroy]
  before_action :set_tags, only: %i[new edit create update]

  def index
    @tags = defined?(Tag) && Album.reflect_on_association(:tags) ? Tag.order(:name) : []

    @albums = current_user.albums
                          .includes(album_records: [:before_image_attachment, :after_image_attachment])
                          .order(created_at: :asc)

    @albums = @albums.includes(:tags) if Album.reflect_on_association(:tags)

    if params[:q].present?
      keyword = "%#{ActiveRecord::Base.sanitize_sql_like(params[:q].strip)}%"
      if Album.reflect_on_association(:tags)
        @albums = @albums.left_joins(:tags)
                         .where("albums.title LIKE ? OR albums.description LIKE ? OR tags.name LIKE ?", keyword, keyword, keyword)
                         .distinct
      else
        @albums = @albums.where("albums.title LIKE ? OR albums.description LIKE ?", keyword, keyword)
      end
    end

    if params[:tag_id].present? && Album.reflect_on_association(:tags)
      @albums = @albums.joins(:tags).where(tags: { id: params[:tag_id] }).distinct
    end
  end

  def new
    @album = current_user.albums.build
    @album.album_records.build
  end

  def show
    @album_records = @album.album_records
                            .includes(:before_image_attachment, :after_image_attachment)
                            .order(created_at: :asc)

    @before_record = @album.before_record
    @after_record = @album.after_record
  end

  def edit
    @album = current_user.albums
                         .includes(album_records: [:before_image_attachment, :after_image_attachment])
                         .find(params[:id])
  end

  def create
    @album = current_user.albums.build(album_params)
    apply_new_tags(@album)

    if @album.save
      redirect_to albums_path, notice: "アルバムを作成しました。"
    else
      @album.album_records.build if @album.album_records.empty?
      render :new, status: :unprocessable_entity
    end
  end

  def update
    @album.assign_attributes(album_params)
    apply_new_tags(@album)

    if @album.save
      redirect_to album_path(@album), notice: "アルバムを更新しました。"
    else
      @album = current_user.albums
                           .includes(album_records: [:before_image_attachment, :after_image_attachment])
                           .find(@album.id)
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @album.destroy
    redirect_to albums_path, notice: "アルバムを削除しました。"
  end

  private

  def set_album
    @album = current_user.albums.find(params[:id])
  end

  def set_tags
    @tags = defined?(Tag) ? Tag.order(:name) : []
  end

  def apply_new_tags(album)
    return unless defined?(Tag) && album.respond_to?(:tag_ids)

    raw_names = params.dig(:album, :new_tag_names).to_s
    return if raw_names.blank?

    names = raw_names.split(/[,、]/).map(&:strip).reject(&:blank?).uniq
    return if names.empty?

    tags = names.map { |name| Tag.find_or_create_by!(name: name) }
    current_ids = Array(album.tag_ids).reject(&:blank?).map(&:to_i)
    album.tag_ids = (current_ids + tags.map(&:id)).uniq
  end

  def album_params
    permitted = [
      :title,
      :description,
      :started_on,
      :before_image,
      :after_image,
      :before_record_id,
      :after_record_id,
      { album_records_attributes: [:id, :title, :memo, :before_date, :after_date, :before_image, :after_image, :_destroy] }
    ]
    permitted << { tag_ids: [] } if Album.reflect_on_association(:tags)

    params.require(:album).permit(*permitted)
  end
end
