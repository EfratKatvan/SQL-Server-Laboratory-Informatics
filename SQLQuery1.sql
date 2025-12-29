CREATE DATABASE FinalPojectEfratDB
GO 
USE FinalPojectEfratDB
go
create table Medicine(medicineId int primary key identity,
nameMedicine varchar(20)/*NOT NULL  UNIQUE*/) 
go
create table Germs(germsId int primary key identity,nameGerms varchar(20)/*NOT NULL  UNIQUE*/,
describe varchar(50),dateRecognize date/*NOT NULL*/,medicineId int foreign key references Medicine(medicineId),
medicineDateRecognize date) 
go
create table Test(germsId int not null foreign key references Germs(germsId),
medicineId int not null foreign key references Medicine(medicineId),dateTest date,
statusTest varchar(10) CHECK(statusTest IN('dead','dying','alive'))) 
go
alter table Test
add constraint Tt primary key (germsId,medicineId)
go
create table Archive(nameGerms varchar(20),
germsId int,dateTest date,
nameMedicine varchar(20),statusArcchive varchar(10)) 
go
create table ErrorMessage(messageContaint varchar(300),
messageDate DateTime)
go
use FinalPojectEfratDB
go
INSERT into [dbo].[Medicine] values('UNTI'),('ACAMOL'),('PENITZILIN'),('ASPARIN')
insert into [dbo].[Germs](nameGerms,describe,dateRecognize) values ('PASTI',null,'01/01/1997'),('PASTI','VERY SLIM','05/22/1997')
,('YOCUS','VERY OLD','07/30/1998'),('KARUS',null,'02/05/1999'),('BAKTUS',null,'05/18/1999')
insert into TEST values(1,3,'02/05/2024 12:05','alive'),(2,3,'02/06/2024 17:25','alive'),(3,6,'02/02/2024 11:05','dying')


--ex 1
create view G_SHUTS_VW  
as
select m.nameMedicine as 'שם תרופה',g.nameGerms as 'שם חיידק',g.medicineDateRecognize as 'תאריך מציאת התרופה'
from  Medicine m join Germs g 
on m.medicineId=g.medicineId

select * from G_SHUTS_VW 

--ex 1*
create proc ADD_TEST_SQL @nameG varchar(100),@nameM varchar(100),@dateE datetime,@status varchar(100)
as
begin 

       declare @idG int=(select germsId from Germs where nameGerms=@nameG)
       declare @idM int=(select medicineId from Medicine where nameMedicine=@nameM)
	   begin try
       
       if (@nameG is null )
           raiserror ('germ is not exist' ,17,20)
       if (@nameM is null )
           raiserror ('medicine is not exist' ,17,20)
	   if exists(SELECT 1 FROM TEST WHERE germsId = @nameG AND medicineId = @nameM)
		    raiserror ('התרופה נוסתה כבר על חיידק' ,17,20)
	   if (@status  not IN('dead','dying','alive'))
	     raiserror ('סטטוס הניסוי שגוי' ,17,20)

	   insert into [dbo].[Test] values(@idG,@idM,@dateE,@status)
       if(@status='dead')
       BEGIN
             exec MOVE_TO_ARCHIVE @idG
            update  germs set   [dateRecognize]=@dateE where [germsId]=@idG
       END
 end try
 begin catch
    insert  ErrorMessage values (error_message(),getdate())
	print error_message()
 end catch
end
--ex 2
alter proc UPDATE_STATUs  @medicineid int,@germid int,@reactiontype VARCHAR (10)
as
begin
update Test set statusTest=@reactiontype where germsId=@germid and medicineid=@medicineid
if(@reactiontype='dead')
begin
exec MOVE_TO_ARCHIVE @germid
update GERMS set medicineDateRecognize=getdate() where germsId=@germid 
end
end

exec UPDATE_STATUs @medicineid=2 ,@germid=3,@reactiontype='dying'

select * from Test
--ex 3
alter proc MOVE_TO_ARCHIVE @germid int
as
begin
begin try

	if(not exists(select germsId from TEST where  germsId=@germid))
raiserror (50001 ,17,20)
		insert into Archive  select g.nameGerms,g.germsId,t.dateTest,m.nameMedicine,'dead' from Germs g join Test t
		on t.germsId=g.germsId join Medicine m on t.medicineId=m.medicineId
		where g.germsId=@germid
		delete Test where germsId=@germid
	
end try
begin catch
	print error_number()
end catch
end

--ex 4
--a
create proc STAYING_ALIVE @germsId int,@medicineId int
as
begin

	if (DATEDIFF(mm,(select dateTest from Test where germsId=@germsId and medicineId=@medicineId),getdate())>2)
		exec UPDATE_STATUS @medicineId,@germsId,'alive'
end
--b
alter proc MY_CURSOR
as
begin
	declare @date date
	declare @gernid int
	declare @medicine int
	declare @status varchar(100)
 declare crs cursor
 for select germsId,medicineId,dateTest,statusTest from Test
 open crs
 fetch next from crs into @gernid,@medicine,@date,@status
 while(@@FETCH_STATUS=0)
 begin
	if(@status='dying')
		exec STAYING_ALIVE @gernid,@medicine
 fetch next from crs into @gernid,@medicine,@date,@status
 end
 close crs
 deallocate crs
end

select * from test
exec  MY_CURSOR 
--ex 5
create trigger MY_CURSOR_trigger on test
for update
as
begin
declare @germ int
declare @medicine int
 if(update(statusTest))
 begin
	select @germ= germsId from inserted
	select @medicine=medicineId from inserted
	if((select statusTest from inserted)='dying')
		exec STAYING_ALIVE @germ,@medicine
 end
end

update Test set statusTest='dying' where germsId=1 and medicineId=2
select * from test

--ex 6

/*בפרוצדורה בסעיף 2 בדקנו האם הוכנס סטטוס מת
ואם כן שלחנו פרוצדורה שתעביר לארכיון
אפשר לעשות טריגר שברגע של עדכון הסטטוס למת הוא יפעיל את הפרוצדורה של העברת החידק לארכיון
אפשר להוריד את הבדיקות תקינות שבפונקציה שהיא בודקת אם מעדכנים קוד חיידק לא תקין כי הטריגר גם כך לא יופעל*/

--ex 7
create function TEST_TO_GERM(@germsId int)
returns int
as
begin
declare @count1 int,@count2 int
select @count1 = count(medicineId) from [dbo].[Test] where [germsId]=@germsId
select @count2 = count(*) from [dbo].[Archive] where [germsId]=@germsId
return @count1+@count2
end

--ex 8
create function GERM_FOR_SHUT(@name varchar(20))
returns @t table(germsId int,nameMedicine varchar(20))
as
begin
insert into @t   select germsId, nameMedicine from [dbo].[Germs] g join [dbo].[Medicine] m
on g.medicineId=m.medicineId
where @name=m.nameMedicine
return 
end

select * from Germs
select * from Medicine
insert into [dbo].[Germs](nameGerms,describe,dateRecognize,medicineId) values ('KORONA',null,'01/01/1997',1),('COVID19','VERY SLIM','05/22/1997',2)
select * from dbo.GERM_FOR_SHUT('UNTI')

--EX 9
alter function GERM_MOST_PRENSISTENT()
returns  @t table(nameGerms varchar(20))
as
begin
declare @count int=(select top 1  count(*)cnt from 
( select germsId from [dbo].Test    
union all
select germsId  from [dbo].Archive )q
group by q.germsId 
order by cnt desc)

insert into @t   select g.nameGerms from [dbo].[Germs] g join Test t
on g.germsId=t.germsId 
group by g.nameGerms
having  count(*)=@count
union all
select nameGerms from Archive group by nameGerms having  count(*)=@count
return 
end

--ex 10(בעיה)
declare @sql varchar(max)
set @sql=' '
select @sql= @sql+ concat('[' + cast(year(dateTest) as varchar(4)) + ']', ',')

from (
 select distinct year(dateTest) as dateTest
 from Test
 union
 select distinct year(dateTest) as dateTest
 from Archive)years

set @sql=SUBSTRING(@sql,0,len(@sql))

declare @pivot varchar(max)
set @pivot=' 
select * from
(select germsId,year(dateTest) as year  FROM Test
union all
select germsId,year(dateTest) as year  FROM Archive)q
pivot(count(germsId)for year in(' +@sql +')) pvt'
exec (@pivot)

--ex 11
SELECT nameGerms, Test_Type, Test_Date
FROM (SELECT   g.nameGerms, MIN(t.dateTest) AS MinDate, MAX(t.dateTest) AS MaxDate
    FROM Test t JOIN Germs g ON t.germsId = g.germsId GROUP BY g.nameGerms
) AS SourceTable UNPIVOT ( Test_Date FOR Test_Type IN (MinDate, MaxDate)) AS UnpivotTable;

 
select * from Test
select * from [dbo].[Archive]
select * from Germs


insert into TEST values(3,1,'02/05/2024 12:05','alive'),(3,2,'02/06/2024 17:25','alive'),(1,2,'02/02/2024 11:05','dying')
insert into Archive values('PASTI',1,'06/16/2006',1,'true')
select * from dbo.GERM_MOST_PRENSISTENT()


