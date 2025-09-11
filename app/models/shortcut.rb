# == Schema Information
#
# Table name: shortcuts
#
#  id          :bigint(8)        not null, primary key
#  account_id  :bigint(8)        not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  entity_id   :bigint(8)
#  entity_type :string
#  status      :string           default("auto")
#
class Shortcut < ApplicationRecord
    enum status: {
        pinned: 'pinned',
        hide: 'hide',
        auto: 'auto',
    }

    belongs_to :account
    belongs_to :entity, polymorphic: true
    belongs_to :page, foreign_key: 'entity_id', optional: true
    belongs_to :group, foreign_key: 'entity_id', optional: true
end
