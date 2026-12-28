# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Pipelines::Breaker do
  it 'requires an endpoint' do
    breaker = described_class.new

    expect(breaker).not_to be_valid
    expect(breaker.errors[:endpoint]).to be_present
  end

  it 'rejects duplicate endpoints' do
    described_class.create!(endpoint: 'llm', consecutive_failures: 0)

    duplicate = described_class.new(endpoint: 'llm', consecutive_failures: 0)

    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:endpoint]).to be_present
  end

  it 'counts failures without tripping' do
    breaker = described_class.create!(endpoint: 'llm', consecutive_failures: 2)

    expect(breaker).not_to be_tripped
  end

  it 'is tripped once a trip timestamp exists' do
    breaker = described_class.create!(
      endpoint: 'llm',
      consecutive_failures: 3,
      tripped_at: Time.current,
      last_reason: 'connection refused',
    )

    expect(breaker).to be_tripped
  end
end
