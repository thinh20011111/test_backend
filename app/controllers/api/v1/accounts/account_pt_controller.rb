# frozen_string_literal: true

class Api::V1::Accounts::AccountPtController < Api::BaseController
  include Authorization

  before_action -> { doorkeeper_authorize! :write, :'write:accounts' }
  before_action :require_user!
  END_POINT = ENV['END_POINT_PT']
  USERNAME_PT = ENV['USERNAME_PT']
  PASSWORD_PT = ENV['PASSWORD_PT']

  def index
    url = "#{END_POINT}/api/v1/users/token"
    payload = {
      client_id: "kh68ldooeeza1mhqhjg8kqhib1ndvl96",
      client_secret: "e6sDtmc3S207hlaMUT7siVGOBNzKhKBM",
      response_type: "code",
      grant_type: "password",
      scope: "upload",
      username: USERNAME_PT,
      password: PASSWORD_PT
    }
   return HTTP.headers('X-Auth-Token' => @token, 'X-User-Id' => USER_ID).post(url, json: payload)
  end


end
