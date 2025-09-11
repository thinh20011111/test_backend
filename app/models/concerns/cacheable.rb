# frozen_string_literal: true

module Cacheable
  extend ActiveSupport::Concern

  module ClassMethods
    @cache_associated = []

    def cache_associated(*associations)
      @cache_associated = associations
    end

    def with_includes
      includes(@cache_associated)
    end

    def associations
      @cache_associated
    end

    def cache_ids
      select(:id, :updated_at)
    end

    def order_by_ids(ids, klass = Status)
      status_arel = klass.arel_table
      case_statement = Arel::Nodes::Case.new
      ids.each_with_index do |id, index|
        case_statement.when(status_arel[:id].eq(id)).then(index)
      end
      order(case_statement)
    end

    def order_by_months(month = Time.now.utc.month, column = :birth_month, klass = AccountGeneralInformation)
      status_arel = klass.arel_table
      case_statement = Arel::Nodes::Case.new
      case_statement.when(status_arel[column].lt(month)).then(status_arel[column] + 12)
      case_statement.when(status_arel[column].gteq(month)).then(status_arel[column])

      order(case_statement)
    end
  end
end
