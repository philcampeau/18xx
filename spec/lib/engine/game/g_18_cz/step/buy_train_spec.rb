# frozen_string_literal: true

require 'spec_helper'

describe Engine::Game::G18CZ::Step::BuyTrain do
  subject(:step) { described_class.allocate }

  let(:corporation) { instance_double(Engine::Corporation) }

  describe '#pass_if_cannot_buy_train?' do
    it 'does not pass while the corporation still must buy a runnable train' do
      allow(step).to receive(:must_buy_train?).with(corporation).and_return(true)

      expect(step.pass_if_cannot_buy_train?(corporation)).to be(false)
    end

    it 'passes once the corporation no longer must buy a train' do
      allow(step).to receive(:must_buy_train?).with(corporation).and_return(false)

      expect(step.pass_if_cannot_buy_train?(corporation)).to be(true)
    end
  end
end
