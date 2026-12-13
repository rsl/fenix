# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kit::Form do
  it 'renders one fold per spec group with the group labels and open state' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call)
    folds = form.css('.kit-fold')

    expect(folds.count).to eq(3)
    expect(folds.map { |fold| fold.at('.kit-fold-trigger').text }).to eq(['Idea', 'Dimensions', 'Seed'])
    expect(folds.first.at('.kit-fold-trigger')['aria-expanded']).to eq('true')
    expect(folds.drop(1).map { |fold| fold.at('.kit-fold-trigger')['aria-expanded'] }).to all(eq('false'))
  end

  it 'renders one control per spec knob, named by key' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call)

    expect(%w[idea expander depth aspect resolution seed].map { |key| form.at("#knob_#{key}") }).to all(be_truthy)
  end

  it 'lets fold states override the spec open flag by label' do
    form = Nokogiri::HTML.fragment(
      Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}, fold_states: { 'Idea' => false, 'Dimensions' => true }).call
    )
    folds = form.css('.kit-fold')

    expect(folds.first.at('.kit-fold-trigger')['aria-expanded']).to eq('false')
    expect(folds[1].at('.kit-fold-trigger')['aria-expanded']).to eq('true')
    expect(folds.last.at('.kit-fold-trigger')['aria-expanded']).to eq('false')
  end

  it 'renders display-only without a url — no action, no submit' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call).at('form')

    expect(form['action']).to be_nil
    expect(form.css('button[type="submit"]')).to be_empty
  end

  it 'renders exactly one submit with the action when a url is given' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}, url: '/runs').call)

    expect(form.at('form')['action']).to eq('/runs')
    expect(form.css('button[type="submit"]').count).to eq(1)
  end

  it 'passes the last seed through to the seed knob' do
    without = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call)
    with = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}, last_seed: 42).call)

    expect(without.at('button[data-action="kit--seed#reuse"]')).to be_nil
    expect(with.at('button[data-action="kit--seed#reuse"]')['data-kit--seed-last-value']).to eq('42')
  end
end
