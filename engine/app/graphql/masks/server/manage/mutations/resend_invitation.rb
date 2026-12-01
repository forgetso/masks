module Masks
  module Server
    module Manage
      module Mutations
        class ResendInvitation < BaseMutation
          requires :support

          argument :uuid, ID

          field :actor, Types::ActorType, null: false
          field :delivered, Boolean, null: false
          field :url, String

          def resolve(uuid:)
            actor = actor!(uuid)

            refuse!("#{actor.identifier} has already accepted an invitation") if actor.activated?
            needs!(:security, "handing over a link masks cannot mail") unless ActorMailer.deliverable?

            Invitations.open(actor: actor, journey: Masks::Server::Journey.manage(viewer)).merge(actor: actor)
          end
        end
      end
    end
  end
end
