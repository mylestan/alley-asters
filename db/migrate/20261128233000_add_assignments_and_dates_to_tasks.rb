class AddAssignmentsAndDatesToTasks < ActiveRecord::Migration[8.1]
  def up
    create_table :task_assignments do |t|
      t.references :task, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end
    add_index :task_assignments, [ :task_id, :user_id ], unique: true

    add_column :tasks, :requested_on, :date
    add_column :tasks, :due_on, :date
    add_column :tasks, :due_date_approximate, :boolean, default: false, null: false

    execute "UPDATE tasks SET requested_on = DATE(created_at)"
  end

  def down
    remove_column :tasks, :due_date_approximate
    remove_column :tasks, :due_on
    remove_column :tasks, :requested_on
    drop_table :task_assignments
  end
end
