# frozen_string_literal: true

require './spec/spec_helper'

module Engine
  describe Game::G1833NE::Game do
    subject(:game) { described_class.new(%w[a b c]) }

    let(:train) { double(name: '4', distance: 4, multiplier: nil) }
    let(:phases) { game.phase.phases.map { |phase| double(name: phase[:name], tiles: phase[:tiles]) } }
    let(:offboards) { game.hexes.flat_map { |hex| hex.tile.offboards }.select(&:multi_phase_revenue?) }

    it 'gives every multi-phase off-board a revenue in every phase' do
      expect(offboards).not_to be_empty
      offboards.product(phases).each do |offboard, phase|
        expect { offboard.route_revenue(phase, train) }.not_to raise_error
      end
    end

    it 'pays the phase I revenue through phase II and the phase III revenue through phase IV' do
      offboard = game.hex_by_id('A12').tile.offboards.first
      expect(phases.map { |phase| offboard.route_revenue(phase, train) }).to eq([40, 40, 70, 70, 80])
    end

    it 'colors each phase' do
      expect(phases.map { |phase| game.phase_color(phase.name) })
        .to eq([:yellow, :green, '#98ff98', :brown, '#d2b48c'])
    end
  end
end
