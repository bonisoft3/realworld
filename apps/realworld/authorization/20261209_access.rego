package realworld
import rego.v1

# METADATA
# scope: document
# compile:
#   unknowns: [input.row, input.actor]
allow if {
    input.public_read
    input.action == "select"
}
allow if {
    input.role == "app_user"
    input.action in input.owner_actions
    input.row.owner == input.actor.id
}
