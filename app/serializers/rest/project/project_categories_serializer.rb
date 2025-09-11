class  REST::Project::ProjectCategoriesSerializer < ActiveModel::Serializer
    attributes :id, :text, :icon
  
    def id
      object.id.to_s
    end
  end