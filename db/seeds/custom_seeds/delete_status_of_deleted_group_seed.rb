data = Status.unscoped.where.not(group_id: nil).all.group_by(&:group_id)
data.each do |group_id, statuses|
    unless Group.where(id: group_id).exists?
        statuses.each do |status|
            status.destroy!
            StatusesIndex.import! status
        end
    end
end
