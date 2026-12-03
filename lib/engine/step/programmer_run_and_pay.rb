# frozen_string_literal: true

require_relative '../action/pass'
require_relative '../action/program_disable'

module Engine
  module Step
    module ProgrammerRunAndPay
      def activate_program_run_and_pay(entity, program)
        return unless program.corporation == entity

        reason = run_and_pay_disable_reason(entity, program)
        return [disable_run_and_pay(program, reason)] if reason

        run_and_pay_actions(entity, program)
      end

      def run_and_pay_actions(entity, _program)
        [Action::Pass.new(entity)] if @round.step_for(entity, 'pass') == self
      end

      def run_and_pay_disable_reason(entity, program)
        return 'phase change' if program.phase_ended?(@game)

        trains = last_run_trains(entity)
        return 'there is no previous run' if trains.empty?

        'a train from the previous run is gone' unless (trains - entity.trains).empty?
      end

      def disable_run_and_pay(program, reason)
        Action::ProgramDisable.new(
          program.entity,
          reason: reason,
          original_type: program.type,
          corporation: program.corporation,
        )
      end

      def last_operating_info(entity)
        entity.operating_history[entity.operating_history.keys.max]
      end

      def last_run_trains(entity)
        routes = last_operating_info(entity)&.routes || {}
        routes.reject { |_train, connection_hexes| connection_hexes.empty? }.keys
      end
    end
  end
end
