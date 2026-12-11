# frozen_string_literal: true

require './spec/spec_helper'

module Engine
  module Part
    describe RevenueCenter do
      subject { RevenueCenter.new('0') }

      describe '#parse_revenue' do
        it 'parses an integer' do
          expect(subject.parse_revenue('20')).to eq(
            yellow: 20,
            green: 20,
            brown: 20,
            gray: 20,
            diesel: 20,
          )
        end

        it 'parses revenue for different colors and diesels' do
          actual = subject.parse_revenue('yellow_20|brown_40|diesel_80')
          expected = { yellow: 20, brown: 40, diesel: 80 }

          expect(actual).to eq(expected)
        end

        it 'parses revenue for all different colors' do
          actual = subject.parse_revenue('yellow_30|green_40|brown_50|gray_70')
          expected = { yellow: 30, green: 40, brown: 50, gray: 70 }

          expect(actual).to eq(expected)
        end
      end

      context 'with multi-phase revenue' do
        subject { RevenueCenter.new('I/II_10|III_30|IV/V_0', multi_phase: '1') }

        let(:train) { double(name: '4', distance: 4, multiplier: nil) }

        it 'is a multi-phase revenue' do
          expect(subject.multi_phase_revenue?).to be(true)
        end

        it 'parses revenue by phase name' do
          expect(subject.revenue).to eq('I' => 10, 'II' => 10, 'III' => 30, 'IV' => 0, 'V' => 0)
        end

        it 'renders one revenue for each group of phases' do
          expect(subject.revenue_to_render).to eq(%w[I II] => 10, %w[III] => 30, %w[IV V] => 0)
        end

        it 'pays the revenue of the current phase' do
          expect(subject.route_revenue(double(name: 'II', tiles: %i[yellow]), train)).to eq(10)
          expect(subject.route_revenue(double(name: 'III', tiles: %i[yellow green]), train)).to eq(30)
        end

        it 'raises when no revenue is given for the current phase' do
          expect { subject.route_revenue(double(name: 'VI', tiles: %i[yellow]), train) }.to raise_error(KeyError)
        end
      end
    end
  end
end
