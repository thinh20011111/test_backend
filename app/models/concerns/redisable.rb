# frozen_string_literal: true

module Redisable
  extend ActiveSupport::Concern

  private

  def redis
    $redis
  end
end
