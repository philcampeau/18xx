# frozen_string_literal: true

require './spec/spec_helper'
require 'view/game/part/multi_phase_revenue'

module View
  module Game
    module Part
      describe MultiPhaseRevenue do
        let(:game) { double('Game') }
        let(:revenues) { { %w[I II] => 10, %w[III] => 0 } }
        let(:phase_colors) { { 'I' => '#ffff00', 'II' => '#00ff00', 'III' => '#00ff00' } }
        let(:component) { described_class.new(nil, revenues: revenues, game: game) }
        let(:children) { component.render[:content].flat_map { |box| box[:content] } }

        before do
          allow(game).to receive(:phase_color) { |phase_name| phase_colors[phase_name] }
          allow(component).to receive(:color_for).and_return(nil)
          allow(component).to receive(:h) { |tag, props, content = nil| { tag: tag, props: props, content: content } }
        end

        def rendered(tag)
          children.select { |child| child[:tag] == tag }
        end

        it 'fills each box with the color of its first phase' do
          expect(rendered(:rect).map { |rect| rect[:props][:attrs][:fill] }).to eq(%w[#ffff00 #00ff00])
        end

        it 'fills the corner of a box with the color of its last phase when it differs' do
          expect(rendered(:polygon).map { |corner| corner[:props][:attrs][:fill] }).to eq(%w[#00ff00])
        end

        it 'labels each box with its phases' do
          expect(rendered(:text).map { |label| label[:content] }).to eq(%w[I/II III])
        end

        it 'shows a dash for no revenue' do
          expect(rendered('text.number').map { |text| text[:content] }).to eq(%w[10 —])
        end
      end
    end
  end
end
