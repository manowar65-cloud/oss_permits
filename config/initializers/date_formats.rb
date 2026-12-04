
Date::DATE_FORMATS[:inspection_time] = "%Y-%m-%d %H:%M:%S.%L" unless Date::DATE_FORMATS[:inspection_time]
Time::DATE_FORMATS[:inspection_time] = "%Y-%m-%d %H:%M:%S.%L" unless Time::DATE_FORMATS[:inspection_time]
Time::DATE_FORMATS[:EntryDate] = lambda { |time| "#{time.month}/#{time.day}/#{time.year}" }
Date::DATE_FORMATS[:EntryDate] = lambda { |date| "#{date.month}/#{date.day}/#{date.year}" }  # If any fields are pure Date objects

puts "Date formats loaded"