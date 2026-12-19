# frozen_string_literal: true

require "date"
require "sequel"
require_relative "../bgg/types"

module BoardgamesVoting
  module GroupPlays
    class NewPlay < Data.define(:group_id, :boardgame_id, :played_on, :participant_ids, :recorded_by_user_id, :notes)
      MAX_NOTES_LENGTH = 500

      def initialize(**kwargs)
        super(
          **kwargs,
          played_on: normalize_date!(kwargs[:played_on]),
          participant_ids: normalize_participants!(kwargs[:participant_ids]),
          notes: normalize_notes!(kwargs[:notes])
        )
      end

      private

      def normalize_participants!(participant_ids)
        ids = Array(participant_ids).uniq
        raise ArgumentError, "Select at least one participant." if ids.empty?

        ids
      end

      def normalize_date!(played_on)
        return played_on if played_on.is_a?(Date)

        Date.iso8601(played_on.to_s.strip)
      rescue Date::Error
        raise ArgumentError, "Please enter a valid play date."
      end

      def normalize_notes!(notes)
        cleaned = notes.to_s.strip
        return nil if cleaned.empty?
        if cleaned.length > MAX_NOTES_LENGTH
          raise ArgumentError, "Notes must be at most #{MAX_NOTES_LENGTH} characters."
        end

        cleaned
      end
    end

    PlayRecord = Data.define(
      :id, :group_id, :boardgame_id, :boardgame_name, :boardgame_bgg_id,
      :boardgame_thumbnail_url, :played_on, :notes, :participant_names,
      :recorded_by_name, :created_at
    ) do
      def bgg_url
        Bgg.game_url(boardgame_bgg_id)
      end
    end

    class Repository
      DEFAULT_LIMIT = 20

      LIST_COLUMNS = [
        Sequel[:group_plays][:id],
        Sequel[:group_plays][:group_id],
        Sequel[:group_plays][:boardgame_id],
        Sequel[:boardgames][:name].as(:boardgame_name),
        Sequel[:boardgames][:bgg_id].as(:boardgame_bgg_id),
        Sequel[:boardgames][:thumbnail_url].as(:boardgame_thumbnail_url),
        Sequel[:group_plays][:played_on],
        Sequel[:group_plays][:notes],
        Sequel[:users][:display_name].as(:recorded_by_name),
        Sequel[:group_plays][:created_at]
      ].freeze

      def initialize(db)
        @db = db
      end

      def record(new_play)
        @db.transaction do
          play_id = insert_play(new_play)
          insert_participants(play_id:, participant_ids: new_play.participant_ids)
          @db[:users_unplayed].where(boardgame_id: new_play.boardgame_id, user_id: new_play.participant_ids).delete
          play_id
        end
      end

      def list_for_group(group_id, limit: DEFAULT_LIMIT, offset: 0)
        rows = play_rows_for_group(group_id).limit(limit, offset).all
        return [] if rows.empty?

        participants_by_play = participant_names_by_play(rows.map { |row| row[:id] })
        rows.map { |row| hydrate_play(row, participants_by_play.fetch(row[:id], [])) }
      end

      def count_for_group(group_id) = @db[:group_plays].where(group_id:).count
      def delete_for_group(id:, group_id:) = @db[:group_plays].where(id:, group_id:).delete

      def last_played_by_boardgame(group_id:, participant_ids:)
        ids = Array(participant_ids).uniq
        return {} if ids.empty?

        recency_dataset(group_id:, participant_ids: ids).to_h { |row| [row[:boardgame_id], row[:last_played_on]] }
      end

      private

      def insert_play(new_play)
        @db[:group_plays].insert(
          group_id: new_play.group_id,
          boardgame_id: new_play.boardgame_id,
          recorded_by_user_id: new_play.recorded_by_user_id,
          played_on: new_play.played_on,
          notes: new_play.notes,
          created_at: Time.now.utc
        )
      end

      def insert_participants(play_id:, participant_ids:)
        rows = participant_ids.map { |user_id| { group_play_id: play_id, user_id: } }
        @db[:group_play_participants].multi_insert(rows)
      end

      def recency_dataset(group_id:, participant_ids:)
        boardgame_col = Sequel[:group_plays][:boardgame_id]
        played_col = Sequel[:group_plays][:played_on]
        @db[:group_plays]
          .join(:group_play_participants, group_play_id: :id)
          .where(
            Sequel[:group_plays][:group_id] => group_id,
            Sequel[:group_play_participants][:user_id] => participant_ids
          )
          .group(boardgame_col)
          .select(boardgame_col, Sequel.function(:max, played_col).as(:last_played_on))
      end

      def play_rows_for_group(group_id)
        plays = Sequel[:group_plays]
        @db[:group_plays]
          .join(:boardgames, id: :boardgame_id)
          .left_join(:users, id: plays[:recorded_by_user_id])
          .where(plays[:group_id] => group_id)
          .select(*LIST_COLUMNS)
          .order(Sequel.desc(plays[:played_on]), Sequel.desc(plays[:id]))
      end

      def participant_names_by_play(play_ids)
        rows = participant_rows_for_plays(play_ids)
        rows.each_with_object(Hash.new { |hash, key| hash[key] = [] }) do |row, grouped|
          grouped[row[:group_play_id]] << row[:display_name]
        end
      end

      def participant_rows_for_plays(play_ids)
        users = Sequel[:users]
        @db[:group_play_participants]
          .join(:users, id: :user_id)
          .where(group_play_id: play_ids)
          .select(:group_play_id, users[:display_name])
          .order(users[:display_name], users[:id])
          .all
      end

      def hydrate_play(row, participant_names)
        PlayRecord.new(
          id: row[:id], group_id: row[:group_id], boardgame_id: row[:boardgame_id],
          boardgame_name: row[:boardgame_name], boardgame_bgg_id: row[:boardgame_bgg_id],
          boardgame_thumbnail_url: row[:boardgame_thumbnail_url], played_on: row[:played_on],
          notes: row[:notes], participant_names:, recorded_by_name: row[:recorded_by_name],
          created_at: row[:created_at]
        )
      end
    end
  end
end
