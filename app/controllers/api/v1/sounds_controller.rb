class Api::V1::SoundsController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:groups' }
  before_action :require_user!

  def index
    @sound =  load_sound.page(params[:page]).per(limit_param(20))
    render json: @sound, adapter: :json, each_serializer: REST::Sound::SoundSerializer,
                 root: 'data', meta: { total: load_sound.count }
  end

  private
  
  def load_sound
    Sound.where(status: :approved).reorder(id: :desc)
  end
end
