# frozen_string_literal: true

require 'spec_helper'

module Engine
  describe Game::G1833NE::Game do
    let(:game) { Game::G1833NE::Game.new(%w[a b c]) }
    let(:bp) { game.corporation_by_id('B&P') }
    let(:hr) { game.corporation_by_id('HR') }
    let(:providence) { game.hex_by_id('F25') }
    let(:stonington) { game.hex_by_id('F27') }
    let(:fall_river) { game.hex_by_id('G26') }
    let(:route_struct) { Struct.new(:phase, :train, :corporation, :stops, :visited_stops, :hexes, :all_hexes) }

    def start(corporation)
      game.share_pool.transfer_shares(corporation.presidents_share.to_bundle, game.players.first)
      share_price = game.stock_market.par_prices.find { |price| price.price == 100 }
      corporation.share_price = share_price
      share_price.corporations << corporation
      game.place_home_token(corporation)
      game.bank.spend(300, corporation)
    end

    def lay(hex_id, tile_name, edges)
      tile = game.tiles.find { |t| t.name == tile_name }
      raise "no #{tile_name} rotation for #{edges}" unless (0..5).find do |rotation|
        tile.rotate!(rotation)
        tile.exits.sort == edges.sort
      end

      game.hex_by_id(hex_id).lay(tile)
      game.graph.clear
    end

    def route(corporation, *hexes)
      train = game.depot.trains.find { |t| t.name == '2' }
      stops = hexes.map { |hex| hex.tile.city_towns.first }
      route_struct.new(game.phase, train, corporation, stops, stops, hexes, hexes)
    end

    def operate(corporation)
      game.instance_variable_set(:@round, game.send(:new_operating_round))
      game.round.after_setup
      game.process_action(Action::Pass.new(corporation)) until game.round.current_entity == corporation
    end

    before do
      start(bp)
      lay('F27', '3', [2, 3])
    end

    describe '#buyable_ferries' do
      it 'needs the ferry to connect to Boston' do
        expect(game.buyable_ferries(bp)).to be_empty
      end

      it 'offers each connected ferry once track reaches Boston' do
        lay('G24', '58', [1, 3])

        expect(game.buyable_ferries(bp)).to contain_exactly(providence, stonington)
      end

      it 'needs the corporation to have the cost in its treasury' do
        lay('G24', '58', [1, 3])
        bp.spend(bp.cash - game.ferry_cost + 1, game.bank)

        expect(game.buyable_ferries(bp)).to be_empty
      end

      it 'is empty once the ferries are removed in phase IV' do
        lay('G24', '58', [1, 3])
        game.phase.next! until game.phase.name == 'IV'

        expect(game.buyable_ferries(bp)).to be_empty
      end
    end

    describe 'buying a ferry' do
      before { lay('G24', '58', [1, 3]) }

      def buy(hex)
        item = game.round.active_step.buyable_items(bp).find { |i| i.description.include?(hex.id) }
        game.process_action(Action::SpecialBuy.new(bp, item: item))
      end

      it 'can be bought during track and token, one per turn' do
        operate(bp)
        expect(game.round.actions_for(bp)).to include('lay_tile', 'special_buy')

        buy(stonington)

        expect(bp.cash).to eq(260)
        expect(game.ferry_owner(stonington)).to eq(bp)
        expect(stonington.assigned?('new_ferry')).to be(true)
        expect(stonington.tile.icons.map(&:image)).to eq(['/icons/1833_ne/stonington_ferry_token.svg'])
        expect(game.round.active_step).to be_a(Game::G1833NE::Step::TrackAndToken)
        expect(game.round.actions_for(bp)).to include('lay_tile')
        expect(game.round.actions_for(bp)).not_to include('special_buy')
      end

      it 'keeps track and token open while a ferry is still buyable' do
        operate(bp)
        step = game.round.active_step
        allow(step).to receive(:can_lay_tile?).and_return(false)
        allow(step).to receive(:can_place_token?).and_return(false)
        expect(step.actions(bp)).to eq(%w[special_buy pass])

        buy(stonington)

        expect(game.round.active_step).not_to be_a(Game::G1833NE::Step::TrackAndToken)
      end

      it 'is not offered once track and token is done' do
        operate(bp)
        game.process_action(Action::Pass.new(bp))

        expect(game.round.actions_for(bp)).not_to include('special_buy')
      end

      it 'moves the New ferry bonus to the latest ferry bought' do
        game.buy_ferry!(bp, stonington)
        game.buy_ferry!(bp, providence)

        expect(stonington.assigned?('new_ferry')).to be(false)
        expect(providence.assigned?('new_ferry')).to be(true)
      end

      it 'keeps the New bonus while ferries remain unsold' do
        game.buy_ferry!(bp, stonington)
        game.flip_ferry_bonus_to_last!(bp)

        expect(stonington.assigned?('new_ferry')).to be(true)
      end

      it 'rejects a ferry the corporation cannot buy' do
        operate(bp)
        item = Item.new(description: 'Fall River ferry (G26)', cost: game.ferry_cost)

        expect { game.process_action(Action::SpecialBuy.new(bp, item: item)).maybe_raise! }
          .to raise_error(GameError, /cannot buy/)
      end

      it 'flips the bonus to Last once the buyer of the last ferry runs' do
        start(hr)
        (game.ferry_hexes - [stonington]).each { |hex| game.buy_ferry!(hr, hex) }
        game.buy_ferry!(bp, stonington)

        game.flip_ferry_bonus_to_last!(hr)
        game.flip_ferry_bonus_to_last!(nil)
        expect(stonington.assigned?('new_ferry')).to be(true)

        game.flip_ferry_bonus_to_last!(bp)
        expect(stonington.assigned?('new_ferry')).to be(false)
        expect(stonington.assigned?('last_ferry')).to be(true)
        expect(game.ferry_revenue(stonington)).to eq(30)
      end
    end

    describe 'ferry revenue' do
      before { lay('G24', '58', [1, 3]) }

      it 'matches the rulebook example: Providence (New) and Stonington on a 2 train' do
        game.buy_ferry!(bp, stonington)
        game.buy_ferry!(bp, providence)
        run = route(bp, providence, stonington)

        expect(game.revenue_for(run, run.stops)).to eq(80)
        expect(game.revenue_str(run)).to include('Providence ferry +$30', 'Stonington ferry +$20')
      end

      it 'only pays for ferries in stops the route counts' do
        game.buy_ferry!(bp, stonington)
        run = route(bp, providence, stonington)
        run.stops = [providence.tile.city_towns.first]

        expect(game.revenue_for(run, run.stops)).to eq(20)
      end

      it 'only pays the corporation that owns the ferry' do
        start(hr)
        game.buy_ferry!(hr, stonington)
        run = route(bp, providence, stonington)

        expect(game.revenue_for(run, run.stops)).to eq(30)
      end
    end

    describe 'removing the ferries' do
      it 'clears ferry ownership, markers and icons' do
        lay('G24', '58', [1, 3])
        game.buy_ferry!(bp, stonington)
        game.event_remove_ferries!

        expect(game.ferry_owner(stonington)).to be_nil
        expect(stonington.assignments).to be_empty
        expect(game.ferry_hexes.flat_map { |hex| hex.tile.icons.map(&:name) }.grep(/ferry/)).to be_empty
        expect(game.counted_ferries(bp, [providence, stonington].map { |hex| hex.tile.city_towns.first })).to be_empty
      end
    end
  end
end
