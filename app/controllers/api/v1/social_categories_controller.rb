
class Api::V1::SocialCategoriesController < Api::BaseController
    before_action -> { doorkeeper_authorize! :read }
    before_action :require_user!
  
    def index
      @social_categories = SocialCategory.all
      render json: @social_categories, each_serializer: REST::SocialCategorySerializer
    end
end