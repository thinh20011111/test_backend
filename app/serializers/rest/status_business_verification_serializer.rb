# frozen_string_literal: true

class REST::StatusBusinessVerificationSerializer < ActiveModel::Serializer
    include RoutingHelper
  
    attributes :id, :status, :tax_code, :company

    has_one :business_registration, serializer: REST::Lightweight::MediaAttachmentSerializer

    attribute :note, if: :status_business_verification?

    def status_business_verification?
      object.status == 'rejected'
    end
    
  end
  