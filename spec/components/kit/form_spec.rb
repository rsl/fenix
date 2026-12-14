# frozen_string_literal: true

require 'rails_helper'
require 'nokogiri'

RSpec.describe Components::Kit::Form do
  it 'renders one fold per spec group with the group labels and open state' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}, scope: 't2i').call)
    folds = form.css('.kit-fold')

    expect(folds.map { |fold| fold['data-kit--fold-scope'] }).to all(eq('t2i'))
    expect(folds.count).to eq(5)
    expect(folds.map { |fold| fold.at('.kit-fold-trigger').children.find(&:text?).text.strip })
      .to eq(['Model', 'Prompt', 'LoRAs', 'Settings', 'Print finishing'])
    expect(folds.first.at('.kit-fold-trigger')['aria-expanded']).to eq('true')
    expect(folds[1].at('.kit-fold-trigger')['aria-expanded']).to eq('true')
    expect(folds.last.at('.kit-fold-trigger')['aria-expanded']).to eq('false')
  end

  it 'renders one control per spec knob, named by key' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call)

    expect(%w[model idea expander depth aspect resolution seed steps sampler scheduler shift cfg]
      .map { |key| form.at("#knob_#{key}") }).to all(be_truthy)
  end

  it 'carries the summary line on the folds that declare summary keys' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call)
    triggers = form.css('.kit-fold-trigger')

    expect(triggers.first.at('.kit-fold-summary')).to be_nil
    expect(triggers[3].at('.kit-fold-summary').text)
      .to eq('4:5 · 2048 · 20 · 1')  end

  it 'reads scoped fold overrides by the cookie key the client writes' do
    form = Nokogiri::HTML.fragment(
      Components::Kit::Form.new(
        spec: Comfy::FormSpec::T2I, values: {}, scope: 't2i',
        fold_states: { 't2i:Settings' => true, 't2i:Prompt' => false },
      ).call
    )
    folds = form.css('.kit-fold')

    expect(folds[0].at('.kit-fold-trigger')['aria-expanded']).to eq('true')
    expect(folds[1].at('.kit-fold-trigger')['aria-expanded']).to eq('false')
    expect(folds[3].at('.kit-fold-trigger')['aria-expanded']).to eq('true')
  end

  it 'lets fold states override the spec open flag by label' do
    form = Nokogiri::HTML.fragment(
      Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}, fold_states: { 'Prompt' => false, 'Print finishing' => true }).call
    )
    folds = form.css('.kit-fold')

    expect(folds[1].at('.kit-fold-trigger')['aria-expanded']).to eq('false')
    expect(folds.last.at('.kit-fold-trigger')['aria-expanded']).to eq('true')
  end

  it 'groups the print-finishing knobs into toggle cells — the toggle plus its followers' do
    form = Nokogiri::HTML.fragment(
      Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: { 'sharpen_on' => 'false' }).call
    )
    fold = form.css('.kit-fold').last
    cells = fold.css('.kit-toggle-cell')

    expect(cells.count).to eq(4)
    expect(cells[0].css('.kit-toggle-cell-knobs input')).not_to be_empty
    expect(cells[0].css('.kit-toggle-cell-knobs input[name=sharpen_amount]')).not_to be_empty
    expect(cells[0].at('input[type=checkbox]')['checked']).to be_nil
    expect(cells[0][:class]).to include('is-off')
    expect(cells[3].at('input[type=checkbox][name=dither_on]')).to be_truthy
  end

  it 'renders display-only without a url — no action, no submit' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call).at('form')

    expect(form['action']).to be_nil
    expect(form.css('button[type="submit"]')).to be_empty
  end

  it 'renders exactly one submit with the action when a url is given' do
    form = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}, url: '/runs', reset_url: '/runs/reset').call)

    expect(form.at('form')['action']).to eq('/runs')
    submits = form.css('button[type="submit"]')
    expect(submits.count).to eq(2)
    expect(submits[0].text).to eq('Submit')
    expect(submits[0]['formaction']).to be_nil
    expect(submits[1].text).to eq('Reset')
    expect(submits[1]['formaction']).to eq('/runs/reset')
    expect(submits[1]['formmethod']).to eq('post')
  end

  it 'passes the last seed through to the seed knob' do
    without = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}).call)
    with = Nokogiri::HTML.fragment(Components::Kit::Form.new(spec: Comfy::FormSpec::T2I, values: {}, last_seed: 42).call)

    expect(without.at('button[data-action="kit--seed#reuse"]')).to be_nil
    expect(with.at('button[data-action="kit--seed#reuse"]')['data-kit--seed-last-value']).to eq('42')
  end
end
