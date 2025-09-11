class Api::V1::ShortcutsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:shortcuts' }
  before_action :require_user!
  before_action :set_shortcut, only: [:update]

  def index
    @shortcuts = load_shortcut
    render json: @shortcuts, each_serializer: REST::ShortcutSerializer
  end

  # def create
  #   unless params[:entity_type].class_exists?
  #     raise Mastodon::ValidationError, 'entity_type không hợp lệ'
  #   end
  #   entity_class = params[:entity_type].constantize
  #   entity = entity_class.find(params[:entity_id])
  #   @shortcuts = Shortcut.create!(shortcut_params.merge(account_id: current_account.id))
  #   render json: @shortcuts, serializer: REST::ShortcutSerializer
  # end

  def create
    if shortcut_params[:shortcuts].present?
      rows = Shortcut.where(id: shortcut_params[:shortcuts].map { |row| row['id'] })
      has_shortcut = shortcut_params[:shortcuts].each_with_object({}) do |object, hash|
        hash[object[:id]] = object
      end
      rows = rows.each do |row|
        row.status = has_shortcut[row.id][:status]
        row.updated_at = Time.now.utc
      end

      Shortcut.upsert_all(rows.map(&:attributes), unique_by: :id)
    end
    render_empty_success
  end


  private

  def set_shortcut
    @shortcut = Shortcut.find(params[:id])
  end

  def load_shortcut
    block_page_scope = Shortcut.where.not(entity_type: 'Page').or(Shortcut.where(entity_type: 'Page').where.not(entity_id: current_account.excluded_from_timeline_page_ids))
    @shortcuts = Shortcut.includes(group: [:banner], page: [:avatar_media, :page_categories, :banner])
                         .where(account: current_account).merge(block_page_scope)
                         .order(status: :desc, updated_at: :desc)
    @shortcuts.page(params[:page]).per(limit_param(20))
  end

  def shortcut_params
    params.permit(shortcuts: [:id, :status])
  end

  def shortcut_update_params
    params.permit(
      :status
    )
  end


end
