Rails.application.config.after_initialize do
  ActiveRecord::ConnectionAdapters::AbstractAdapter.class_eval do
    alias_method :original_column_for_attribute, :column_for_attribute

    def column_for_attribute(attribute)
      column = original_column_for_attribute(attribute)
      if column.nil? && attribute.name.present?
        table_name = attribute.relation.name
        columns_hash = schema_cache.columns_hash(table_name)
        attribute_name = attribute.name.to_s
        
        column = columns_hash.values.find { |c| c.name.casecmp(attribute_name).zero? }
      end
      column
    end
  end
end
