module Masks
  module Server
    module Manage
      module Mutations
        class VerifyEmail < BaseMutation
          requires :support

          argument :uuid, ID

          field :actor, Types::ActorType, null: false
          field :delivered, Boolean, null: false
          field :url, String

          def resolve(uuid:)
            actor = actor!(uuid)

            refuse!("#{actor.identifier} has no email address") if actor.email.blank?
            refuse!("#{actor.email} is already confirmed") if actor.email_verified_at.present?
            needs!(:security, "handing over a link masks cannot mail") unless ActorMailer.deliverable?

            Verifications.open(actor: actor, journey: Masks::Server::Journey.manage(viewer)).merge(actor: actor)
          end
        end
      end
    end
  end
end
