# encoding: UTF-8
module CJLivePath
  # Observe native Select's group-entry transition, not clicks in our own tool.
  class AxisEntryObserver < Sketchup::ModelObserver
    def initialize(model)
      @path = Array(model.active_path)
      @generation = 0
    end

    def select_tool?(model)
      model.tools.active_tool_id == 21022 && model.tools.active_tool.nil?
    end

    def onActivePathChanged(model)
      parent, @path = @path, Array(model.active_path)
      return if parent == @path
      token = (@generation += 1)
      entered = @path
      group = entered.last
      return if @history || entered.size != parent.size + 1 || entered[0...-1] != parent
      return unless model == Sketchup.active_model && select_tool?(model) && CJLivePath.axis?(group) && !group.locked?

      # Never close a context or select a tool inside an observer notification.
      UI.start_timer(0, false) do
        next unless token == @generation && model == Sketchup.active_model && select_tool?(model)
        next unless Array(model.active_path) == entered && CJLivePath.axis?(group) && !group.locked?
        next unless model.close_active && Array(model.active_path) == parent
        CJLivePath.reopen(group)
      rescue StandardError => e
        warn "CJLivePath: #{e.message}"
      end
    end

    # Undo/redo can restore an edit path. It must not immediately be closed again.
    def onTransactionUndo(model)
      stamp = (@generation += 1)
      @history = stamp
      @path = Array(model.active_path)
      UI.start_timer(0, false) { @history = nil if @history == stamp }
    end
    alias onTransactionRedo onTransactionUndo
  end

  class AxisEntryAppObserver < Sketchup::AppObserver
    def expectsStartupModelNotifications; true; end
    def onNewModel(model)
      return if !model || model.instance_variable_get(:@cj_live_path_entry)
      observer = AxisEntryObserver.new(model)
      model.instance_variable_set(:@cj_live_path_entry, observer) if model.add_observer(observer)
    end
    alias onOpenModel onNewModel
    alias onActivateModel onNewModel
  end

  unless @entry_app
    @entry_app = AxisEntryAppObserver.new
    Sketchup.add_observer(@entry_app)
  end
  @entry_app.onNewModel(Sketchup.active_model)
end
