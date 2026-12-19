# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kit::Knob do
  it 'renders a text knob with rows as a textarea carrying the raw value' do
    knob = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:idea), value: 'a lighthouse', name: 'idea')
    field = Nokogiri::HTML.fragment(knob.call).at('textarea')

    expect(field['name']).to eq('idea')
    expect(field['id']).to eq('knob_idea')
    expect(field['rows']).to eq('4')
    expect(field.text).to eq('a lighthouse')
  end

  it 'renders a text knob without rows as a plain input' do
    knob = Comfy::FormSpec::Knob::Text.new(key: :brief)
    field = Nokogiri::HTML.fragment(Components::Kit::Knob.new(knob: knob, value: 'sky', name: 'brief').call).at('input')

    expect(field['type']).to eq('text')
    expect(field['value']).to eq('sky')
  end

  it 'renders a select knob with the spec options, humanized, default preselected' do
    knob = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:expander), value: nil, name: 'expander')
    select = Nokogiri::HTML.fragment(knob.call).at('select')

    expect(select['name']).to eq('expander')
    expect(select.css('option').map { |option| option['value'] }).to eq(%w[none natural_language tags ideogram])
    expect(select.css('option').map(&:text)).to eq(['None', 'Natural language', 'Tags', 'Ideogram'])
    expect(select.at('option[selected]')['value']).to eq('natural_language')
  end

  it 'renders an explicit select value over the default' do
    knob = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:expander), value: 'tags', name: 'expander')
    select = Nokogiri::HTML.fragment(knob.call).at('select')

    expect(select.at('option[selected]')['value']).to eq('tags')
  end

  it 'renders a number knob bounded and stepped, falling back to the default when blank' do
    number = Comfy::FormSpec::Knob::Number.new(key: :width, bounds: 512..2048, step: 64, default: 1024)
    field = Nokogiri::HTML.fragment(Components::Kit::Knob.new(knob: number, value: nil, name: 'width').call).at('input')

    expect(field['type']).to eq('number')
    expect(field['min']).to eq('512')
    expect(field['max']).to eq('2048')
    expect(field['step']).to eq('64')
    expect(field['value']).to eq('1024')
  end

  it 'renders the seed as a non-steppable field marked optional, with clear and the die' do
    knob = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:seed), value: nil, name: 'seed')
    document = Nokogiri::HTML.fragment(knob.call)
    field = document.at('input.kit-input')
    actions = document.css('button.kit-knob-action')

    expect(field['type']).to eq('text')
    expect(field['inputmode']).to eq('numeric')
    expect(field['data-kit--seed-target']).to eq('value')
    expect(document.at('input[type="number"]')).to be_nil
    expect(document.at('.kit-knob-optional').text).to eq('optional')
    expect(actions.map { |button| button['data-action'] }).to eq(['kit--seed#random', 'kit--seed#clear'])
  end

  it 'renders reuse-last only when a last seed exists, at the right of the actions' do
    knob = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:seed), value: nil, name: 'seed', last_seed: 12_345)
    actions = Nokogiri::HTML.fragment(knob.call).css('button.kit-knob-action')

    expect(actions.count).to eq(3)
    expect(actions.first['data-action']).to eq('kit--seed#random')
    expect(actions.last['data-action']).to eq('kit--seed#reuse')
    expect(actions.last['data-kit--seed-last-value']).to eq('12345')
  end

  it 'renders the seed value raw — blank means no value attribute at all' do
    blank = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:seed), value: nil, name: 'seed')
    pinned = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:seed), value: 99, name: 'seed')

    expect(Nokogiri::HTML.fragment(blank.call).at('input.kit-input').key?('value')).to be(false)
    expect(Nokogiri::HTML.fragment(pinned.call).at('input.kit-input')['value']).to eq('99')
  end

  it 'marks half knobs with the half modifier class, full-width knobs without' do
    half = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:expander), value: nil, name: 'expander')
    full = Components::Kit::Knob.new(knob: Comfy::FormSpec::T2I.find(:idea), value: nil, name: 'idea')

    expect(Nokogiri::HTML.fragment(half.call).at('.kit-knob')['class']).to include('kit-knob-half')
    expect(Nokogiri::HTML.fragment(full.call).at('.kit-knob')['class']).to eq('kit-knob')
  end

  it 'raises on an unknown kind' do
    rogue = Class.new(Comfy::FormSpec::Knob::Text) { def self.kind = :glyph }.new(key: :rogue)

    expect { Components::Kit::Knob.new(knob: rogue, value: nil, name: 'rogue').call }
      .to raise_error(ArgumentError, /unknown knob kind: :glyph/)
  end
end
