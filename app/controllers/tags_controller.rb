# app/controllers/tags_controller.rb
class TagsController < ApplicationController
  before_action :authenticate_user!

  def create
    name = params[:name].to_s.strip
    if name.blank?
      render json: { error: "タグ名を入力してください" }, status: :unprocessable_entity
      return
    end

    tag = Tag.find_or_create_by!(name: name)
    render json: { id: tag.id, name: tag.name }, status: :created
  rescue ActiveRecord::RecordInvalid => e
    render json: { error: e.record.errors.full_messages.join(", ") }, status: :unprocessable_entity
  end
end
