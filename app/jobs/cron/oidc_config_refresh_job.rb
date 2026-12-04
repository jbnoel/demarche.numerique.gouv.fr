# frozen_string_literal: true

class Cron::OidcConfigRefreshJob < Cron::CronJob
  self.schedule_expression = "every day at 11:00"

  def perform
    KeycloakConfig.refresh! if KeycloakService.enabled?
    FranceConnectConfig.refresh! if FranceConnectService.enabled?
    FranceConnectPlusConfig.refresh! if FranceConnectPlusService.enabled?
    ProConnectConfig.refresh! if ProConnectService.enabled?
  end
end
