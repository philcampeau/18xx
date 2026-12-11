# frozen_string_literal: true

require_relative '../../../step/route'

module Engine
  module Game
    module G1833NE
      module Step
        class Route < Engine::Step::Route
          def pass!
            @game.flip_ferry_bonus_to_last!(current_entity)
            super
          end
        end
      end
    end
  end
end
