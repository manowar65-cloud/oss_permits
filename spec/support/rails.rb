# Rails-specific test helpers and configurations
# Provides common Rails testing patterns and utilities

# Custom matchers for Rails models
RSpec::Matchers.define :have_valid_associations do
  match do |model|
    model.valid?
  end

  failure_message do |model|
    "Expected #{model.class.name} to have valid associations, but got errors: #{model.errors.full_messages.join(', ')}"
  end
end

# Helper for testing model validations
def expect_validation_error(model, attribute, message = nil)
  model.valid?
  if message
    expect(model.errors[attribute]).to include(message)
  else
    expect(model.errors[attribute]).to be_present
  end
end

# Helper for testing successful model creation
def expect_successful_creation(model)
  expect(model).to be_persisted
  expect(model).to have_valid_associations
end

# Helper for testing enum values
def expect_enum_to_include(model_class, enum_name, values)
  values.each do |value|
    expect(model_class.send(enum_name.to_s.pluralize)).to include(value.to_s => value.to_i)
  end
end

# Helper for testing scopes
def expect_scope_to_return(scope, expected_count)
  expect(scope.count).to eq(expected_count)
end

# Time helpers for testing
def freeze_time(&block)
  current_time = Time.current
  Timecop.freeze(current_time) do
    block.call
  end
end

def travel_to(time, &block)
  Timecop.travel(time) do
    block.call
  end
end