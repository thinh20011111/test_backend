class Api::V1::ChatLinksController < Api::BaseController
  before_action -> { doorkeeper_authorize! :read, :'read:groups' }
  before_action :require_user!

  SN_URL = ENV['WEB_DOMAIN']

  def index
    input_url = params[:input_url]

    endpoint = input_url.split('/')[2]

    entity_type = input_url.split('/')[3]

    entity_id = input_url.split('/')[4]

    if endpoint != SN_URL
      render json: { image_url: 'https://s3.hn-1.cloud.cmctelecom.vn/sn-web/images/icon_favorite/LogoEmso.79893ace.svg', input_url: input_url }
      return
    end

    case entity_type
    when 'page'
      @entity = Page.where(id: entity_id).or(Page.where(username: entity_id)).first
    when 'group'
      @entity = Group.where(id: entity_id).or(Group.where(username: entity_id)).first
    when 'event'
      @entity = Event.find_by(id: entity_id)
    when 'grow'
      @entity = Project.find_by(id: entity_id)
    when 'user'
      @entity = Account.where(id: entity_id).or(Account.where(username: entity_id)).first
    when 'posts'
      @entity = Status.find_by(id: entity_id)
    when 'course'
      url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/courses/#{entity_id}/detail")
      token = doorkeeper_token.token
      response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
      unless response.code == 200
        raise Mastodon::ValidationError, 'Có lỗi xảy ra, vui lòng thử lại sau.'
      end
      @entity = JSON.parse(response.body)
      return render json: {
        "title": @entity['title'],
        "image_url": @entity['preview_url'],
        "input_url": input_url,
      }
    when 'product'
      url = URI.parse("#{ENV['END_POINT_MARKETPLACE']}/api/v1/products/#{entity_id}/detail")
      token = doorkeeper_token.token
      response = HTTP.headers('Authorization' => 'Bearer ' + token).get(url)
      unless response.code == 200
        raise Mastodon::ValidationError, 'Có lỗi xảy ra, vui lòng thử lại sau.'
      end
      JSON.parse(response.body)
      @entity = JSON.parse(response.body)
      return render json: {
        "title": @entity['title'],
        "image_url": @entity['preview_url'],
        "input_url": input_url,
      }
    else
      render json: { image_url: 'https://s3.hn-1.cloud.cmctelecom.vn/sn-web/images/icon_favorite/LogoEmso.79893ace.svg', input_url: input_url }
      return
    end
    render json: @entity, serializer: REST::ChatLink::ChatLinkSerializer,
           entity_type: entity_type, input_url: input_url
  end
end
