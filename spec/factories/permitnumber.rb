# spec/factories/permitnumber.rb
FactoryBot.define do
  factory :permitnumber do
    electricnumber { 1000 }
    buildingnumber { 2000 }
    plumbingnumber { 3000 }
    gasnumber { 4000 }
    cinumber { 5000 }
    utilnumber { 6000 }
    conumber { 7000 }
    year { Date.today.year.to_s }
    ticketnumber { 1 }
    appnumber { 1 }
  end
end