
# Structured Puma logging for ELK
if Rails.env.production?
  # Override Puma's default logger to use structured format
  module Puma
    class Launcher
      alias_method :original_log, :log

      def log(str)
        if str.include?("Worker") && str.include?("booted")
          # Parse worker boot message
          match = str.match(/Worker (\d+) \(PID: (\d+)\) booted in ([\d.]+)s, phase: (\d+)/)
          if match
            worker_id, pid, boot_time, phase = match.captures
            Rails.logger.info({
              timestamp: Time.current.iso8601,
              level: 'INFO',
              event: 'puma_worker_boot',
              log_type: 'system_log',
              system_log: {
                puma: {
                  worker_id: worker_id.to_i,
                  pid: pid.to_i,
                  boot_time: "#{boot_time}s",
                  phase: phase.to_i
                }
              }
            }.to_json)
          end
        elsif str.include?("Consider running Puma in single-mode")
          Rails.logger.warn({
            timestamp: Time.current.iso8601,
            level: 'WARN',
            event: 'puma_warning',
            log_type: 'system_log',
            system_log: {
              puma: {
                warnings: [
                  "Consider running Puma in single-mode (workers = 0) in order to reduce memory overhead.",
                  "Set the `silence_single_worker_warning` option to silence this warning message."
                ]
              }
            }
          }.to_json)
        else
          original_log(str)
        end
      end
    end
  end
end
