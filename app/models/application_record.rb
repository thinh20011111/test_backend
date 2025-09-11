# frozen_string_literal: true

class ApplicationRecord < ActiveRecord::Base
  self.abstract_class = true

  include Remotable
  # REPLICAS = [:primary_replica1, :primary_replica2]
  # connects_to database: { writing: :primary, reading: REPLICAS.sample }

  class << self
    def update_index(_type_name, *_args, &_block)
      super if Chewy.enabled?
    end
  end

  def boolean_with_default(key, default_value)
    value = attributes[key]

    if value.nil?
      default_value
    else
      value
    end
  end

  def self.matching(field, operation, value)
    raise ArgumentError, 'Field not specified' unless field.present?
    return none unless value.present?

    sanitized = sanitize_sql_like(value.strip)
    pattern = case operation
              when :contains
                "%#{sanitized}%"
              when :starts_with
                "#{sanitized}%"
              when :ends_with
                "%#{sanitized}"
              when :is
                sanitized
              else
                raise ArgumentError, "Unknown operation #{operation}"
              end

    where(arel_table[field].matches(pattern))
  end

  def self.matches_array(field, delimiter, value)
    raise ArgumentError, 'Field not specified' unless field.present?
    raise ArgumentError, 'Delimiter not specified' unless delimiter.present?
    return none unless value.present?

    where(
      Arel::Nodes::NamedFunction.new(
        'array_to_string',
        [
          arel_table[field],
          Arel::Nodes.build_quoted(sanitize_sql(delimiter)),
        ]
      ).matches("%#{sanitize_sql_like(value.strip)}%")
    )
  end

  # def parse_wkt(location)
  #   return nil if location.nil?
  #   point = RGeo::Geographic.spherical_factory(srid: 4326).parse_wkt(location.to_s)
  #   {
  #     'lat': point.latitude,
  #     'lng': point.longitude,
  #   }
  # end
end
